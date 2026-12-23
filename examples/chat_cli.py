#!/usr/bin/env python3
"""Minimal streaming chat client for a local Ollama server.

No third-party dependencies (stdlib only).

Usage:
    python examples/chat_cli.py                # default model
    python examples/chat_cli.py qwen2.5:7b-instruct-q4_K_M

Exit with /bye or Ctrl+C.
"""
import json
import sys
import urllib.request

OLLAMA_URL = "http://localhost:11434/api/chat"
DEFAULT_MODEL = "qwen2.5:7b-instruct-q4_K_M"


def stream_chat(model: str, history: list) -> str:
    payload = json.dumps({"model": model, "messages": history, "stream": True}).encode()
    req = urllib.request.Request(
        OLLAMA_URL, data=payload, headers={"Content-Type": "application/json"}
    )
    reply_parts = []
    with urllib.request.urlopen(req, timeout=120) as resp:
        for line in resp:
            if not line.strip():
                continue
            chunk = json.loads(line)
            token = chunk.get("message", {}).get("content", "")
            print(token, end="", flush=True)
            reply_parts.append(token)
            if chunk.get("done"):
                break
    print()
    return "".join(reply_parts)


def main() -> None:
    model = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_MODEL
    print(f"Chat client -> {OLLAMA_URL}  (model: {model})")
    print("Type /bye to quit.\n")

    history = [{"role": "system", "content": "你是一个简洁、诚实的中文助手。"}]
    while True:
        try:
            user = input("你: ").strip()
        except (KeyboardInterrupt, EOFError):
            print("\n再见!")
            break
        if not user:
            continue
        if user.lower() in {"/bye", "/exit", "exit", "quit"}:
            break
        history.append({"role": "user", "content": user})
        print("助手: ", end="", flush=True)
        try:
            reply = stream_chat(model, history)
        except urllib.error.URLError as exc:
            print(f"\n[连接失败] Ollama 没有在运行吗? ({exc})")
            print("先运行: scripts/setup_ollama.ps1, 然后确认任务栏有 Ollama 图标。")
            break
        history.append({"role": "assistant", "content": reply})


if __name__ == "__main__":
    main()
