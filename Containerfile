# Kernel and NVIDIA Modules from Universal Blue's tag okay
ARG AKMODS_TAG=ogc-45-7.3.9-ogc2.1.fc45

FROM ghcr.io/ublue-os/akmods-extra:${AKMODS_TAG} AS akmods-extra
FROM ghcr.io/ublue-os/akmods-nvidia-open:${AKMODS_TAG} AS akmods-nvidia

# This part allows scripts to be referenced without being copied into the final image.
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files
COPY --from=akmods-extra /kernel-rpms /kernel-rpms
COPY --from=akmods-nvidia /rpms /akmods-nvidia
# I think this grabs the Fedora image, a minimal image.
FROM quay.io/fedora/fedora-bootc:45

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount-type=cache,dst=/tmp \
    /ctx/build.sh

RUN bootc container lint
