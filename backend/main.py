from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from . import account, admin, analytics, auth, calculator, catch_scores, chat, frogger_scores, memory_scores, notifications, reminders, scores, space_scores, weather
from .cors import add_cors
from .database import Base, SessionLocal, engine
from .drop_bookings import drop_bookings
from .users import ensure_admin

FRONTEND_DIR = Path(__file__).resolve().parent.parent / "frontend"

Base.metadata.create_all(engine)
drop_bookings(engine)
with SessionLocal() as session:
    ensure_admin(session)

app = FastAPI(title="Portfolio")
add_cors(app)


@app.exception_handler(RequestValidationError)
def invalid_request(_: Request, error: RequestValidationError) -> JSONResponse:
    # The default handler echoes the rejected input, which crashes on values such as NaN.
    problems = [
        {"field": str(e["loc"][-1]), "message": e["msg"]} for e in error.errors()
    ]
    return JSONResponse({"detail": problems}, status_code=422)


class FrontendFiles(StaticFiles):
    """Static files that browsers recheck on each visit, so edits show up right away."""

    def file_response(self, *args, **kwargs):
        response = super().file_response(*args, **kwargs)
        response.headers["Cache-Control"] = "no-cache"
        return response


@app.get("/api/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


app.include_router(scores.router)
app.include_router(auth.router)
app.include_router(reminders.router)
app.include_router(notifications.router)
app.include_router(admin.router)
app.include_router(analytics.router)
app.include_router(weather.router)
app.include_router(chat.router)
app.include_router(calculator.router)
app.include_router(space_scores.router)
app.include_router(frogger_scores.router)
app.include_router(catch_scores.router)
app.include_router(memory_scores.router)
app.include_router(account.router)

# Keep this mount last: "/" matches every path, so API routes must be declared above it.
app.mount("/", FrontendFiles(directory=FRONTEND_DIR, html=True), name="frontend")
