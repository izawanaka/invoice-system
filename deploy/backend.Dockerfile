# Varian terkunci dari backend.Dockerfile.
# Beda satu-satunya: dependensi dipasang dari requirements.lock.txt (versi pasti),
# bukan dari rentang >=/< yang membuat reportlab berganti versi tiap rebuild.
# Kode & data tetap bind-mount saat runtime -- invoice_dkp.py TIDAK masuk image.
FROM python:3.12-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends fonts-dejavu-core poppler-utils \
 && rm -rf /var/lib/apt/lists/*

COPY webapp/requirements.lock.txt /tmp/requirements.lock.txt
RUN pip install --no-cache-dir -r /tmp/requirements.lock.txt

WORKDIR /app/webapp
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
