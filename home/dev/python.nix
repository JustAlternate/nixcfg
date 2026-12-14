{ pkgs, ... }:
{
  home.packages = with pkgs; [
    poetry
    SDL2
    SDL2_image
    SDL2_gfx
    (python3.withPackages (
      ps: with ps; [
        accelerate
        altair
        boto3
        duckdb
        einops
        flask
        hypothesis
        jupytext
        keyboard
        marimo
        matplotlib
        mysql-connector
        nbformat
        notebook
        numpy
        ollama
        pandas
        patool
        pillow
        pip
        pipenv
        plotly
        polars
        psutil
        psycopg2
        pyarrow
        pygame
        pygame-sdl2
        pymysql
        requests
        sentencepiece
        sqlglot
        tkinter
        transformers
        virtualenv
      ]
    ))
  ];
}
