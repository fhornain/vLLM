
```bash
podman build -t fedora44-granite-embedded:latest .
```

```bash
podman run -d \
  --name granite-container \
  -p 127.0.0.1:8000:8000 \
  fedora44-granite-embedded:latest
```

```bash
curl --location 'http://localhost:58501/v1/chat/completions' \
--header 'Content-Type: application/json' \
--data '{
  "messages": [
    {
      "content": "You are a helpful assistant.",
      "role": "system"
    },
    {
      "content": "What is the capital of France?",
      "role": "user"
    }
  ]
}'
``` 
