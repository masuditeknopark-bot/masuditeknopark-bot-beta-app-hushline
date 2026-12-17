FROM debian:trixie-slim AS engine
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip
ARG GODOT_VERSION=4.7.2
RUN --mount=type=secret,id=build_ca \
    set -eu; \
    if [ -s /run/secrets/build_ca ]; then export CURL_CA_BUNDLE=/run/secrets/build_ca; fi; \
    curl -fsSL --retry 3 -o /tmp/godot.zip "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
    && unzip -q /tmp/godot.zip -d /tmp/godot \
    && install /tmp/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64 /usr/local/bin/godot

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends libfontconfig1 libgl1 libasound2t64 libx11-6 libxcursor1 libxi6 libxinerama1 libxrandr2 \
    && useradd --create-home --uid 10001 hushline \
    && rm -rf /var/lib/apt/lists/*
COPY --from=engine /usr/local/bin/godot /usr/local/bin/godot
WORKDIR /app
RUN chown hushline:hushline /app
COPY --chown=hushline:hushline project.godot ./
COPY --chown=hushline:hushline UI/ UI/
COPY --chown=hushline:hushline assets/ assets/
COPY --chown=hushline:hushline audio/ audio/
COPY --chown=hushline:hushline characters/ characters/
COPY --chown=hushline:hushline gameplay/ gameplay/
COPY --chown=hushline:hushline lobby/ lobby/
COPY --chown=hushline:hushline maps/ maps/
COPY --chown=hushline:hushline multiplayer/ multiplayer/
COPY --chown=hushline:hushline scenes/ scenes/
COPY --chown=hushline:hushline scripts/ scripts/
COPY --chown=hushline:hushline systems/ systems/
# Godot imports resources inside the image and runs the server as an unprivileged user.
USER hushline
RUN godot --headless --editor --import --quit
EXPOSE 7778/udp 7779/udp 7780/udp
ENTRYPOINT ["godot","--headless","--disable-render-loop","--"]
CMD ["--public-server=alpha"]
