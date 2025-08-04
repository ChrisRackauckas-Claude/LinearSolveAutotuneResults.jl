# LinearSolveAutotuneResults.jl

A community-driven repository for collecting and analyzing LinearSolve.jl autotune benchmark results across different hardware configurations.

## Overview

This repository automatically collects benchmark results from the LinearSolve.jl autotune system via pull requests. Each result includes:

- **Performance data**: CSV file with detailed benchmark results
- **System information**: Comprehensive hardware and software configuration
- **Environment snapshot**: Project.toml with exact package versions
- **Visual results**: PNG plots of benchmark performance
- **Summary**: Markdown report with key findings

## Repository Structure

```
results/
├── 2024-01-15_1430_apple-m2-macos/     # Timestamp + system identifier
│   ├── results.csv                      # Benchmark performance data
│   ├── system_info.csv                  # Detailed system configuration
│   ├── Project.toml                     # Package versions used
│   ├── README.md                        # Human-readable summary
│   └── benchmark_Float64.png            # Performance plots
├── 2024-01-16_0920_intel-i9-linux/
│   └── ...
└── ...
```

## Using This Package

### Load and Analyze Results

```julia
using LinearSolveAutotuneResults

# Load all results
all_results = load_all_results("results")

# Get summary of all systems
summary = get_result_summary("results")

# Analyze by hardware characteristics
analysis = analyze_hardware("results")
println(analysis.by_cpu_vendor)  # Performance by CPU vendor
println(analysis.by_os)          # Performance by OS
println(analysis.by_blas)        # Performance by BLAS implementation
```

### Hardware-Specific Analysis

```julia
# Get mean GFLOPs for all AMD systems
amd_results = filter_by_hardware("results", cpu_vendor="AMD")
amd_summary = combine(groupby(amd_results, :algorithm), :mean_gflops => mean)

# Compare Intel vs AMD vs Apple Silicon
cpu_comparison = analyze_by_cpu_vendor(analysis.full_data)

# Find systems with GPU acceleration
gpu_systems = filter_by_hardware("results", has_cuda=true)
```

### Global Performance Trends

```julia
# Create comprehensive plots
global_plots = create_global_plots("results")

# Get hardware leaderboard
leaderboard = get_hardware_leaderboard("results")

# Find optimal algorithms by system type  
optimal_algs = find_optimal_algorithms("results")

# Export everything to CSV for external analysis
export_summary_csv("results", "global_analysis.csv")
```

### Compare Specific Systems

```julia
# Compare two specific benchmark runs
comparison = compare_systems(
    "results/2024-01-15_1430_apple-m2-macos",
    "results/2024-01-16_0920_intel-i9-linux"
)
```

## Contributing Results

Results are automatically contributed when you run:

```julia
using LinearSolve, LinearSolveAutotune

# This will create a PR to this repository with your results
results = autotune_setup(telemetry=true)
```

The system will:
1. Run comprehensive benchmarks on your hardware
2. Collect detailed system information
3. Create a properly formatted result folder
4. Submit a pull request with your data

## Analysis Examples

### Find Best Algorithm for Your Hardware

```julia
# Get recommendations for Intel systems with MKL
intel_mkl = filter_by_hardware("results", 
                               cpu_vendor="Intel", 
                               blas_vendor="MKL")

best_for_intel = get_best_algorithms(intel_mkl)
```

### Hardware Performance Comparison

```julia
# Compare performance across different CPU vendors
cpu_analysis = analyze_by_cpu_vendor(analysis.full_data)

# Plot results
cpu_plots = plot_by_cpu_vendor(cpu_analysis)
save_global_plots(Dict(:cpu => cpu_plots), "output_plots")
```

### System Leaderboard

```julia
# Top performing systems overall
top_systems = get_hardware_leaderboard("results", metric=:max_gflops)

# Best systems by category
best_intel = filter(row -> row.cpu_vendor == "Intel", top_systems)
best_amd = filter(row -> row.cpu_vendor == "AMD", top_systems)
best_apple = filter(row -> row.cpu_vendor == "Apple", top_systems)
```

## Data Schema

### results.csv
- `algorithm`: LinearSolve algorithm name
- `eltype`: Element type (Float32, Float64, etc.)
- `size`: Matrix size
- `gflops`: Performance in GFLOPs
- `success`: Whether benchmark succeeded
- Additional timing and memory metrics

### system_info.csv
- Hardware details (CPU, memory, architecture)
- Software environment (Julia version, OS, BLAS)
- Package availability (CUDA, Metal, MKL status)
- Computed categories for easy filtering

## Community Impact

This data helps:
- **Algorithm Selection**: Improve LinearSolve.jl's automatic algorithm choice
- **Performance Optimization**: Identify bottlenecks across hardware
- **Hardware Recommendations**: Guide users toward optimal configurations
- **Research**: Enable studies of numerical linear algebra performance

## Privacy

All contributed data contains only:
- Hardware specifications (publicly available info)
- Software versions and configurations  
- Benchmark performance results

No personal information, file paths, or sensitive data is collected.

## Requirements

- Julia 1.9+
- LinearSolve.jl 2.0+
- See Project.toml for full dependencies

## License

MIT License - see LICENSE file for details.