# ---------- build stage: 扫描 skills/ 生成 data/skills.json ----------
FROM python:3.12-alpine AS build
WORKDIR /app
COPY build/generate.py build/generate.py
COPY data/ data/
COPY catalog/ catalog/
COPY skills/ skills/
COPY public/ /app/dist/
RUN python build/generate.py \
      --global-root skills/global \
      --global-lock catalog/global-lock.json \
      --project-root skills/project \
      --builtin data/builtin.json \
      --copy-file data/copy.zh.json \
      --exclude-file data/exclude.json \
      --examples-file data/examples.json \
      --out /app/dist/data/skills.json

# ---------- runtime: 纯静态 nginx ----------
FROM nginx:1.27-alpine
LABEL org.opencontainers.image.title="codeskill" \
      org.opencontainers.image.description="开源能力库：技能 / 工具大全（静态站点）"
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/healthz >/dev/null || exit 1
