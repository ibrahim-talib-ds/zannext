"""
ZanNext API — configuration loaded from .env
"""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    JWT_SECRET: str
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_MINUTES: int = 15
    REFRESH_TOKEN_DAYS: int = 30
    RESEND_API_KEY: str | None = None
    PUBLIC_WEB_URL: str = "http://localhost:8080"
    CORS_ALLOWED_ORIGINS: str = ""

    DB_HOST: str = "localhost"
    DB_PORT: int = 5432
    DB_NAME: str = "zannext"
    DB_USER: str = "zannext_app"
    DB_PASSWORD: str


settings = Settings()
