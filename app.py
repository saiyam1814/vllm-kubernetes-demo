#!/usr/bin/env python3
"""
vLLM-compatible API server for CPU inference
Provides OpenAI-compatible endpoints using Hugging Face Transformers
"""

from fastapi import FastAPI
from transformers import AutoTokenizer, AutoModelForCausalLM
import torch
import uvicorn
from pydantic import BaseModel
from typing import List, Optional
import time
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="vLLM CPU Demo",
    description="vLLM-compatible API server for CPU inference",
    version="1.0.0"
)

# Global variables for model and tokenizer
model = None
tokenizer = None

def load_model():
    """Load the language model and tokenizer"""
    global model, tokenizer
    
    model_name = "gpt2"
    logger.info(f"Loading model: {model_name}")
    
    try:
        tokenizer = AutoTokenizer.from_pretrained(model_name, padding_side='left')
        model = AutoModelForCausalLM.from_pretrained(
            model_name, 
            torch_dtype=torch.float32,
            device_map="cpu"
        )
        
        if tokenizer.pad_token is None:
            tokenizer.pad_token = tokenizer.eos_token
            
        logger.info("Model loaded successfully!")
        
    except Exception as e:
        logger.error(f"Failed to load model: {e}")
        raise

# Pydantic models for API requests
class CompletionRequest(BaseModel):
    model: str
    prompt: str
    max_tokens: Optional[int] = 50
    temperature: Optional[float] = 0.7

class ChatMessage(BaseModel):
    role: str
    content: str

class ChatCompletionRequest(BaseModel):
    model: str
    messages: List[ChatMessage]
    max_tokens: Optional[int] = 100
    temperature: Optional[float] = 0.7

@app.on_event("startup")
async def startup_event():
    """Load model on startup"""
    load_model()

@app.get("/health")
async def health():
    """Health check endpoint"""
    return {"status": "healthy", "model_loaded": model is not None}

@app.get("/v1/models")
async def list_models():
    """List available models (OpenAI-compatible)"""
    return {
        "object": "list",
        "data": [
            {
                "id": "gpt2",
                "object": "model",
                "created": int(time.time()),
                "owned_by": "huggingface"
            }
        ]
    }

@app.post("/v1/completions")
async def completions(request: CompletionRequest):
    """Text completion endpoint (OpenAI-compatible)"""
    if model is None or tokenizer is None:
        return {"error": "Model not loaded"}
    
    try:
        # Tokenize input
        inputs = tokenizer.encode(request.prompt, return_tensors="pt")
        
        # Generate text
        with torch.no_grad():
            outputs = model.generate(
                inputs,
                max_new_tokens=request.max_tokens,
                temperature=request.temperature,
                do_sample=True,
                pad_token_id=tokenizer.eos_token_id,
                eos_token_id=tokenizer.eos_token_id
            )
        
        # Decode response
        response_text = tokenizer.decode(outputs[0], skip_special_tokens=True)
        generated_text = response_text[len(request.prompt):]
        
        return {
            "id": f"cmpl-{int(time.time())}",
            "object": "text_completion",
            "created": int(time.time()),
            "model": request.model,
            "choices": [{
                "text": generated_text,
                "index": 0,
                "finish_reason": "stop"
            }],
            "usage": {
                "prompt_tokens": len(inputs[0]),
                "completion_tokens": len(outputs[0]) - len(inputs[0]),
                "total_tokens": len(outputs[0])
            }
        }
        
    except Exception as e:
        logger.error(f"Error in completion: {e}")
        return {"error": str(e)}

@app.post("/v1/chat/completions")
async def chat_completions(request: ChatCompletionRequest):
    """Chat completion endpoint (OpenAI-compatible)"""
    if model is None or tokenizer is None:
        return {"error": "Model not loaded"}
    
    try:
        # Use the last message as prompt
        last_message = request.messages[-1].content
        inputs = tokenizer.encode(last_message, return_tensors="pt")
        
        # Generate response
        with torch.no_grad():
            outputs = model.generate(
                inputs,
                max_new_tokens=request.max_tokens,
                temperature=request.temperature,
                do_sample=True,
                pad_token_id=tokenizer.eos_token_id,
                eos_token_id=tokenizer.eos_token_id
            )
        
        # Decode response
        response_text = tokenizer.decode(outputs[0], skip_special_tokens=True)
        generated_text = response_text[len(last_message):].strip()
        
        return {
            "id": f"chatcmpl-{int(time.time())}",
            "object": "chat.completion",
            "created": int(time.time()),
            "model": request.model,
            "choices": [{
                "message": {
                    "role": "assistant",
                    "content": generated_text
                },
                "index": 0,
                "finish_reason": "stop"
            }],
            "usage": {
                "prompt_tokens": len(inputs[0]),
                "completion_tokens": len(outputs[0]) - len(inputs[0]),
                "total_tokens": len(outputs[0])
            }
        }
        
    except Exception as e:
        logger.error(f"Error in chat completion: {e}")
        return {"error": str(e)}

if __name__ == "__main__":
    print("🚀 Starting vLLM CPU Demo Server...")
    print("📝 Note: This is a vLLM-compatible API server running on CPU")
    uvicorn.run(app, host="0.0.0.0", port=8000)