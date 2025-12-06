# backend/auth.py
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

router = APIRouter()

# Simple in-memory user store (replace with DB later)
users = {}

class User(BaseModel):
    email: str
    password: str

@router.post("/register")
def register(user: User):
    if user.email in users:
        raise HTTPException(status_code=400, detail="User already exists")
    users[user.email] = user.password
    return {"message": "User registered successfully"}

@router.post("/login")
def login(user: User):
    if user.email not in users or users[user.email] != user.password:
        raise HTTPException(status_code=401, detail="Invalid credentials")
    return {"message": "Login successful", "token": f"fake-token-for-{user.email}"}
