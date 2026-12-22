from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes.menu import router as menu_router
from app.api.routes.orders import router as orders_router

app = FastAPI(
    title="Cafeteria Management API",
    description="Backend API for the university cafeteria management system",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[],
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_methods=["GET", "POST", "PATCH", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(menu_router, prefix="/api/v1")
app.include_router(orders_router, prefix="/api/v1")


@app.get("/")
def home():
    return {
        "message": "Cafeteria Management API is running!"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy"
    }
