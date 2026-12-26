# HEPLab architecture diagrams

These Mermaid diagrams accompany Adian Jaupi’s [HEPLab project paper](../assets/HEPLab-Project-Documentation.pdf). Solid arrows show runtime calls, data flow, or rendering. Dashed arrows show offline publication or evidence checks.

## System architecture

```mermaid
flowchart TB
    desktop["Windows Workbench<br/>C++20 and Qt 6"] --> worker["Bundled Python worker<br/>JSON Lines over process pipes"]
    local["Local HTTP interface<br/>FastAPI and Uvicorn"] --> jobs["Workbench operations<br/>SQLite job state"]
    cli["Python CLI and<br/>Jupyter notebooks"] --> core["Python science package<br/>I/O, model execution, analysis"]
    worker --> core
    jobs --> core
    core --> rust["Optional Rust kernels<br/>PyO3 boundary"]
    core --> sim["Optional external runtime<br/>PYTHIA8 and DELPHES"]
    core --> outputs["Local runs, analyses<br/>and provenance artifacts"]
    outputs -. curated snapshots .-> web["Public website<br/>ASP.NET Core Razor Pages"]
    source["Engineering Markdown"] --> docs["MkDocs handbook"]
    ci["GitHub Actions"] -. checks .-> core
    ci -. packages .-> desktop
    ci -. checks .-> docs
```

## Windows desktop stack

```mermaid
flowchart TB
    user["Windows user"] --> main["MainWindow<br/>Qt Widgets and application state"]
    main --> views["Event and plot widgets<br/>2D projections, OpenGL 3D, histograms"]
    main --> projects["ProjectStore<br/>Local project metadata and run IDs"]
    main --> client["WorkerClient<br/>QProcess, request IDs, timeout"]
    client <-->|"JSON Lines: stdin and stdout"| worker["Packaged Python worker<br/>Operation dispatch and validation"]
    worker --> ops["Analysis, inspection, simulation<br/>and export operations"]
    ops --> files["Local inputs and result artifacts"]
    ops --> backend["Python reference or<br/>available Rust and PyO3 kernels"]
```

## Public web stack

```mermaid
flowchart TB
    browser["Web browser"] <-->|HTTP| razor["ASP.NET Core 10 Razor Pages<br/>Documentation, gallery, learning, downloads"]
    razor --> content["SiteContentService<br/>Page metadata, navigation, search"]
    content --> markdown["Repository Markdown and MDX<br/>Markdig rendering"]
    razor --> preview["ExperimentPreviewService<br/>Bundled experiment previews"]
    preview --> fixtures["Static public artifacts<br/>Precomputed JSON examples"]
    browser --> client["JavaScript event viewer<br/>Projected 3D with Canvas 2D"]
    client --> fixtures
```

## Recorded-data analysis

```mermaid
flowchart LR
    subgraph ingest["Input and normalization"]
        direction TB
        manifest["Manifest: file identity,<br/>checksum and entry range"] --> reader["Read selected NanoAOD branches<br/>with Uproot and Awkward"]
        reader --> events["Schema-v1 events<br/>Optional raw Parquet cache"]
    end
    subgraph selection["Event and pair selection"]
        direction TB
        pre["Lumisection, trigger<br/>and muon cuts"] --> pair["Rank opposite-charge pairs<br/>by scalar pT sum"]
        pair --> mass["Calculate mass and<br/>apply the mass window"]
    end
    subgraph inference["Outputs and inference"]
        direction TB
        result["Cutflow, mass spectrum,<br/>event IDs and provenance"] --> fit["Configured likelihood fit<br/>or reference comparison"]
    end
    ingest --> selection --> inference
```

## Simulation and numerical verification

```mermaid
flowchart TB
    config["Declared model, geometry and seed"] --> track["Analytic workbench<br/>Ideal helix or bounded field RK4"]
    track --> response["Guide-surface crossings and<br/>configured material or readout model"]
    response --> synthetic["Predicted paths and deposits<br/>Synthetic result with model IDs"]
    checks["Closed-form orbit, DOP853<br/>and Python/Rust parity checks"] -.-> track
    cards["External runtime cards and seed"] --> gen["PYTHIA8<br/>Particle-level generation"]
    gen --> delphes["DELPHES<br/>Card-based detector response"]
    delphes --> root["ROOT simulated events<br/>Analysis or event display"]
```

The analytic and external branches have separate model assumptions. The recorded-data pipeline consumes reconstructed CMS objects under its own selection and provenance contract. The [numerical and dimuon evidence](portfolio-evidence.md) records the scope of each check.

## Rebuild the figures

From the repository root, use Node.js and the pinned Mermaid CLI to regenerate the PDF’s source figures. The CLI uses a Chromium renderer.

```sh
mkdir -p .cache/paper-mermaid
npx --yes --package @mermaid-js/mermaid-cli@11.12.0 mmdc \
  -i docs/engineering/paper-architecture.md \
  -o .cache/paper-mermaid/paper-architecture.md -a docs/assets \
  -e pdf --pdfFit -t neutral
```

The command writes five numbered vector PDFs into `docs/assets/` and leaves the generated Markdown preview in the ignored cache. The paper uses the five PDFs directly.
