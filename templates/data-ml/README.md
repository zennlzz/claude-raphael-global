# __PROJECT_NAME__

    uv sync
    uv run pytest

Options, à ajouter seulement si le projet en a besoin :

    uv sync --extra viz        # marimo, streamlit, streamlit-echarts
    uv sync --extra forecast   # statsforecast, mlforecast
    uv sync --extra docs       # markitdown

    uv run --extra viz marimo edit
    uv run --extra viz streamlit run <fichier>.py

Les données vont dans `data/` (ignoré par Git). Ne jamais commiter de données réelles.
