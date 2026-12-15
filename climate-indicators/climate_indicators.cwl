cwlVersion: v1.2
$namespaces:
  s: https://schema.org/
s:softwareVersion: 2.0.0

$graph:
- class: Workflow
  id: climate-indicators
  label: Climate Indicators
  doc: >
    Stages ERA5-Land monthly WCS observations, calculates the requested
    indicator offline, and packages results in a shared DPH STAC Catalog.
  inputs:
    bbox:
      type: ["null", "string"]
      default: null
      label: Bounding box
      doc: Optional bounding box as west,south,east,north.
    geometry:
      type: ["null", "string"]
      default: null
      label: Search geometry
      doc: Optional Point or Polygon geometry in WKT; provide bbox or geometry.
    indicator:
      type: string
      label: Climate indicator
      doc: Indicator subdataset identifier, for example CDD or Rx5day.
    start_date:
      type: string
      label: Start date
      doc: DPH sends YYYY-MM-DD; processing uses only YYYY-MM.
    end_date:
      type: string
      label: End date
      doc: DPH sends YYYY-MM-DD; processing uses only YYYY-MM.
    time_aggregation:
      type:
        type: enum
        symbols: [M, Q, Y]
      label: Time aggregation
      doc: Monthly, quarterly, or yearly aggregation.
  outputs:
    catalog_uri:
      type: Directory
      label: Climate indicator results
      doc: STAC Catalog with the named plot ZIP, JSON, COG assets, and summary.
      outputSource: stage_out/catalog_dir
  steps:
    stage_in:
      run: "#stage-in"
      in:
        bbox: bbox
        geometry: geometry
        indicator: indicator
        start_date: start_date
        end_date: end_date
        time_aggregation: time_aggregation
      out: [staged_dir]
    process:
      run: "#process"
      in:
        source_dir: stage_in/staged_dir
      out: [results_dir]
    stage_out:
      run: "#stage-out"
      in:
        input_dir: process/results_dir
      out: [catalog_dir]

- class: CommandLineTool
  id: stage-in
  requirements:
    DockerRequirement:
      dockerPull: registry.services.meeo.it/gda_app/gda_app_proj_repo/abbs/eoap-ci:2.0.0-stage-in
    NetworkAccess:
      networkAccess: true
    ResourceRequirement:
      coresMin: 1
      ramMin: 2048
  baseCommand: [python, /app/stage_in.py]
  inputs:
    bbox:
      type: ["null", "string"]
      inputBinding:
        prefix: --bbox=
        separate: false
    geometry:
      type: ["null", "string"]
      inputBinding:
        prefix: --geometry
    indicator:
      type: string
      inputBinding:
        prefix: --indicator
    start_date:
      type: string
      inputBinding:
        prefix: --start-date
    end_date:
      type: string
      inputBinding:
        prefix: --end-date
    time_aggregation:
      type:
        type: enum
        symbols: [M, Q, Y]
      inputBinding:
        prefix: --time-aggregation
    outdir:
      type: string
      default: staged
      inputBinding:
        prefix: --outdir
  outputs:
    staged_dir:
      type: Directory
      outputBinding:
        glob: staged

- class: CommandLineTool
  id: process
  requirements:
    DockerRequirement:
      dockerPull: registry.services.meeo.it/gda_app/gda_app_proj_repo/abbs/eoap-ci:2.0.0-process
    NetworkAccess:
      networkAccess: false
    ResourceRequirement:
      coresMin: 1
      ramMin: 1024
  baseCommand: [python, /app/process.py]
  inputs:
    source_dir:
      type: Directory
      inputBinding:
        prefix: --source-dir
    outdir:
      type: string
      default: results
      inputBinding:
        prefix: --outdir
  outputs:
    results_dir:
      type: Directory
      outputBinding:
        glob: results

- class: CommandLineTool
  id: stage-out
  requirements:
    DockerRequirement:
      dockerPull: docker.io/stormbreaker0/dph-stac-stage-out:1.0.0
    NetworkAccess:
      networkAccess: false
    ResourceRequirement:
      coresMin: 1
      ramMin: 512
  baseCommand: [python, /app/stage_out.py]
  inputs:
    input_dir:
      type: Directory
      inputBinding:
        prefix: --input-dir
    output_dir:
      type: string
      default: stage-out
      inputBinding:
        prefix: --output-dir
  outputs:
    catalog_dir:
      type: Directory
      outputBinding:
        glob: stage-out
