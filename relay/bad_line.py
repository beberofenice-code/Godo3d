#!/usr/bin/env python3
"""A bad phone network between the game and the room server, for the tests:

    python3 relay/bad_line.py PORT SERVER_PORT [LAG JITTER]

Everything takes LAG ms each way, and up to JITTER more. On PORT + 1 it takes orders, one in each line:
    lag 80 40    from now on
    lose 5       so many of 100 pieces come 300 ms late, and all behind them wait, as when one is lost on the way
    hold 4       nothing gets through for 4 s, but the line stays open
    lost 0       nothing gets through any more on the lines there are, and neither end is told, as when a phone goes from
                 Wi-Fi to mobile data. New lines work after so many seconds
    cut 3        every line breaks, and for 3 s nobody gets through
"""
import asyncio
import random
import sys
import time

lag, jitter, lose = 0.0, 0.0, 0.0
held_until = 0.0
lost_until = 0.0
cut_until = 0.0
lines = set()


async def carry(reader, writer, since):
    pieces = asyncio.Queue()

    async def write():
        while True:
            due, piece = await pieces.get()
            while (wait := max(due, held_until) - time.monotonic()) > 0:
                await asyncio.sleep(wait)
            if since < lost_until:
                continue
            if not piece:
                break
            writer.write(piece)
        writer.close()

    task = asyncio.create_task(write())
    due = 0.0
    try:
        while piece := await reader.read(65536):
            late = lag + random.random() * jitter + (0.3 if random.random() < lose else 0.0)
            due = max(due, time.monotonic() + late)
            pieces.put_nowait((due, piece))
        pieces.put_nowait((due, b""))
        await task
    except (ConnectionError, asyncio.CancelledError):
        task.cancel()


async def on_line(reader, writer):
    if time.monotonic() < cut_until:
        writer.transport.abort()
        return
    since = time.monotonic()
    there = await asyncio.open_connection("127.0.0.1", int(sys.argv[2]))
    line = (writer.transport, there[1].transport)
    lines.add(line)
    await asyncio.gather(carry(reader, there[1], since), carry(there[0], writer, since), return_exceptions=True)
    lines.discard(line)


async def on_order(reader, writer):
    global lag, jitter, lose, held_until, lost_until, cut_until
    while words := (await reader.readline()).split():
        numbers = [float(word) for word in words[1:]]
        if words[0] == b"lag":
            lag, jitter = numbers[0] / 1000, numbers[1] / 1000
        elif words[0] == b"lose":
            lose = numbers[0] / 100
        elif words[0] == b"hold":
            held_until = time.monotonic() + numbers[0]
        elif words[0] == b"lost":
            lost_until = time.monotonic() + numbers[0]
        elif words[0] == b"cut":
            cut_until = time.monotonic() + numbers[0]
            for line in list(lines):
                for end in line:
                    end.abort()
    writer.close()


async def main():
    global lag, jitter
    if len(sys.argv) > 4:
        lag, jitter = float(sys.argv[3]) / 1000, float(sys.argv[4]) / 1000
    port = int(sys.argv[1])
    async with await asyncio.start_server(on_line, "127.0.0.1", port), await asyncio.start_server(on_order, "127.0.0.1", port + 1):
        await asyncio.Event().wait()


asyncio.run(main())
