from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from . import account, admin, analytics, auth, calculator, catch_scores, chat, frogger_scores, memory_scores, notifications, reminders, scores, space_scores, weather
from .cors import add_cors
from .database import Base, SessionLocal, engine
from .drop_bookings import drop_bookings
from .users import ensure_admin

Base.metadata.create_all(engine)
drop_bookings(engine)
with SessionLocal() as session:
    ensure_admin(session)

app = FastAPI(title="Luna API")
add_cors(app)


@app.exception_handler(RequestValidationError)
def invalid_request(_: Request, error: RequestValidationError) -> JSONResponse:
    # The default handler echoes the rejected input, which crashes on values such as NaN.
    problems = [
        {"field": str(e["loc"][-1]), "message": e["msg"]} for e in error.errors()
    ]
    return JSONResponse({"detail": problems}, status_code=422)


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
