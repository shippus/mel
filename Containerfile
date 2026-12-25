# Kernel and NVIDIA modules must come from the same Universal Blue tag
ARG AKMODS_TAG=ogc-45-7.3.9-ogc2.1.fc45

FROM ghcr.io/ublue-os/akmods-extra:${AKMODS_TAG} AS akmods-extra
FROM ghcr.io/ublue-os/akmods-nvidia-open:${AKMODS_TAG} AS akmods-nvidia

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files
COPY --from=akmods-extra /kernel-rpms /kernel-rpms
COPY --from=akmods-nvidia /rpms /akmods-nvidia

FROM quay.io/fedora/fedora-bootc:45

# Make /opt a real directory so packages like Brave survive in the image
RUN if [ -L /opt ]; then rm /opt && mkdir /opt; fi

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN bootc container lint
