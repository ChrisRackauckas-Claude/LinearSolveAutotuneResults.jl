# LinearSolve.jl Autotune Results

This directory contains community-contributed benchmark results from the LinearSolve.jl autotune system.

## How Results Are Added

Results are automatically added through pull requests created by the LinearSolve autotune system when users run:

```julia
using LinearSolve, LinearSolveAutotune
results = autotune_setup(telemetry=true)
```

## Folder Structure

Each result folder follows the naming convention: `YYYY-MM-DD_HHMM_system-identifier`

Each folder contains:
- `results.csv` - Detailed benchmark performance data
- `system_info.csv` - Hardware and software configuration
- `Project.toml` - Exact package versions used for benchmarking
- `README.md` - Human-readable summary of results and system info
- `benchmark_*.png` - Performance plots for each element type tested

## Using the Data

Load and analyze these results using the LinearSolveAutotuneResults.jl package:

```julia
using LinearSolveAutotuneResults

# Load all results
all_results = load_all_results(".")

# Analyze by hardware type
analysis = analyze_hardware(".")

# Create global comparison plots
plots = create_global_plots(".")
```

## Contributing

To contribute your system's benchmark results:

1. Install LinearSolve.jl and LinearSolveAutotune.jl
2. Run `autotune_setup(telemetry=true)`
3. Follow the GitHub authentication prompts
4. Your results will be automatically submitted as a pull request

Results help the entire Julia community by improving LinearSolve.jl's automatic algorithm selection across different hardware configurations.

## Privacy

All data is non-sensitive and contains only:
- Hardware specifications
- Software versions  
- Benchmark performance metrics

No personal information or file paths are included.