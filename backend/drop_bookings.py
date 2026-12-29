"""Migration: removes the table of the appointments that the calendar replaced."""

from sqlalchemy import Engine, text


def drop_bookings(engine: Engine) -> None:
    """Deletes the old table with everything in it. Does nothing once it is gone."""
    with engine.begin() as connection:
        connection.execute(text("DROP TABLE IF EXISTS bookings"))
