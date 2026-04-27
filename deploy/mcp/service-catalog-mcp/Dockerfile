FROM node:22-alpine

RUN apk add --no-cache python3 py3-pip && \
    npm install -g supergateway@3.4.3

WORKDIR /app

COPY requirements.txt .
RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -r requirements.txt

COPY service_catalog_mcp.py .

ENV PATH="/opt/venv/bin:${PATH}"

EXPOSE 8081

CMD ["sh", "-c", "supergateway --stdio 'python /app/service_catalog_mcp.py' --outputTransport streamableHttp --streamableHttpPath /mcp --port ${MCP_PORT:-8081} --healthEndpoint /healthz --logLevel info"]
