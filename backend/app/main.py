import asyncio
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from strawberry.fastapi import GraphQLRouter

from app import models  # noqa: F401  (registrasi semua tabel ke metadata)
from app.core.config import settings
from app.core.database import SessionLocal, engine
from app.gql.context import get_context
from app.gql.schema import schema
from app.scheduler import loop_penjadwal
from app.seed import seed
from app.upload import router as upload_router


@asynccontextmanager
async def lifespan(_: FastAPI):
    # Struktur tabel dibuat lewat migrasi Alembic (`alembic upgrade head`) sebelum server start.
    async with SessionLocal() as session:
        await seed(session)
    penjadwal = asyncio.create_task(loop_penjadwal())
    yield
    penjadwal.cancel()
    await engine.dispose()


app = FastAPI(title="Berconnect API", lifespan=lifespan)
app.include_router(GraphQLRouter(schema, context_getter=get_context), prefix="/graphql")
app.include_router(upload_router)

Path(settings.upload_dir).mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=settings.upload_dir), name="uploads")


@app.get("/health")
async def health() -> dict:
    return {"status": "ok"}
