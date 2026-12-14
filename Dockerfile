FROM python:3.13-slim
# CI incorpora el SHA del código para que la API pueda identificar la imagen ejecutada.
ARG APP_VERSION=dev
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 APP_VERSION=${APP_VERSION}
LABEL org.opencontainers.image.revision=${APP_VERSION}
WORKDIR /app
COPY app.py .
# El UID coincide con el contexto de seguridad del Deployment.
USER 10001:10001
EXPOSE 8080
STOPSIGNAL SIGTERM
CMD ["python", "app.py"]
