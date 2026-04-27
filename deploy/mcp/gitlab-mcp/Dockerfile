FROM node:22-alpine

RUN npm install -g \
    supergateway@3.4.3 \
    @modelcontextprotocol/server-gitlab@2025.4.25

EXPOSE 8080

CMD ["sh", "-c", "supergateway --stdio 'npx -y @modelcontextprotocol/server-gitlab' --outputTransport streamableHttp --streamableHttpPath /mcp --port ${MCP_PORT:-8080} --healthEndpoint /healthz --logLevel info"]
