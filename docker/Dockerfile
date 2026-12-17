# syntax=docker/dockerfile:1
ARG JULIA_TAG=x86_64-julia-1.13.5
FROM quay.io/jupyter/julia-notebook:${JULIA_TAG}

USER root
RUN mkdir -p /opt/julia-depot \
    && chown -R jovyan:users /opt/julia-depot \
    && chown -R jovyan:users /home/jovyan

USER ${NB_UID}
ENV JULIA_DEPOT_PATH=/opt/julia-depot \
    JULIA_PROJECT=/opt/tc-baked

USER root
COPY --chown=jovyan:users . /opt/tc-baked

USER ${NB_UID}
WORKDIR /opt/tc-baked

ENV JULIA_CPU_TARGET="generic;sandybridge,-xsaveopt,clone_all;haswell,-rdrnd,base(1);x86-64-v4,-rdrnd,base(1)" \
    JULIA_NUM_PRECOMPILE_TASKS=1 \
    JULIA_PKG_PRECOMPILE_AUTO=0

RUN --mount=type=secret,id=tethyschloris_pat,uid=1000,gid=1000 \
    git config --global url."https://x-access-token:$(cat /run/secrets/tethyschloris_pat)@github.com/".insteadOf "https://github.com/" \
    && julia --project=. --heap-size-hint=5G -e 'using Pkg; Pkg.instantiate()' \
    && git config --global --unset-all url."https://x-access-token:$(cat /run/secrets/tethyschloris_pat)@github.com/".insteadOf

RUN julia --project=. --heap-size-hint=5G -e 'using Pkg; Pkg.add("IJulia")'

RUN julia --project=. --heap-size-hint=5G -e 'using Pkg; Pkg.precompile()'

RUN julia --project=. --heap-size-hint=5G \
    -e 'using TethysChloris; println("TethysChloris loaded OK")'

USER root
RUN rm -rf ${NB_PYTHON_PREFIX}/share/jupyter/kernels/julia-1.13

USER ${NB_UID}
RUN julia -e 'using IJulia; installkernel("Julia"; \
    env=Dict("JULIA_PROJECT"=>ENV["JULIA_PROJECT"]))'

USER root
RUN mkdir -p /opt/tc-data/exercise1 /opt/tc-data/exercise2/Files_validation \
    && curl -fsSL --retry 3 -o /opt/tc-data/exercise1/Ca_Data.mat \
        https://enacit4r-cdn.epfl.ch/change-tethyschloris/2026-11-27/Ca_Data.mat \
    && curl -fsSL --retry 3 -o /opt/tc-data/exercise1/Data_CH-Cha_run.mat \
        https://enacit4r-cdn.epfl.ch/change-tethyschloris/2026-11-27/Data_CH-Cha_run.mat \
    && curl -fsSL --retry 3 -o /opt/tc-data/exercise2/Ca_Data.mat \
        https://enacit4r-cdn.epfl.ch/change-tethyschloris/2026-11-27/Ca_Data.mat \
    && curl -fsSL --retry 3 -o /opt/tc-data/exercise2/Data_CH-Lae_run.mat \
        https://enacit4r-cdn.epfl.ch/change-tethyschloris/2026-11-27/Data_CH-Lae_run.mat \
    && curl -fsSL --retry 3 -o /opt/tc-data/exercise2/Files_validation/Res_CH-Lae.mat \
        https://enacit4r-cdn.epfl.ch/change-tethyschloris/2026-11-27/Res_CH-Lae.mat

COPY --chown=root:root docker/tc-seed-data.sh /usr/local/bin/tc-seed-data.sh
RUN touch /etc/jupyter/jupyter_server_config.py \
    && chmod 0755 /usr/local/bin/tc-seed-data.sh \
    && echo 'import subprocess; subprocess.run(["bash", "/usr/local/bin/tc-seed-data.sh"], check=False)' \
        >> /etc/jupyter/jupyter_server_config.py

USER ${NB_USER}
WORKDIR /home/jovyan/work
