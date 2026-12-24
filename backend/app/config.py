from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime configuration for the KRISHIVEDA FastAPI + Ollama bridge."""

    ollama_base_url: str = "http://127.0.0.1:11434"
    ollama_model: str = "llama3.2:3b"
    ollama_timeout_seconds: float = 90.0
    ollama_num_ctx: int = 2048
    ollama_num_predict: int = 384
    ollama_keep_alive: str = "15m"
    ollama_max_retries: int = 1
    backend_api_token: str = "krishiveda-local-dev-token"
    host: str = "127.0.0.1"
    port: int = 8000
    data_gov_api_key: str = ""
    youtube_api_key: str = ""
    data_gov_agmarknet_resource_id: str = "9ef84268-d588-465a-a308-a864a43d0070"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
