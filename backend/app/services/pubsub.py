"""Broker pesan sederhana di memori untuk GraphQL subscription (chat real-time).

Cukup untuk 1 proses server. Jika nanti server dijalankan >1 worker,
ganti dengan Redis pub/sub.
"""
import asyncio
from collections import defaultdict
from collections.abc import AsyncIterator
from typing import Any


class Broker:
    def __init__(self) -> None:
        self._subs: dict[str, set[asyncio.Queue]] = defaultdict(set)

    def publish(self, channel: str, item: Any) -> None:
        for q in list(self._subs.get(channel, ())):
            q.put_nowait(item)

    async def subscribe(self, channel: str) -> AsyncIterator[Any]:
        q: asyncio.Queue = asyncio.Queue()
        self._subs[channel].add(q)
        try:
            while True:
                yield await q.get()
        finally:
            self._subs[channel].discard(q)
            if not self._subs[channel]:
                self._subs.pop(channel, None)


broker = Broker()
