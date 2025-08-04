# Analysis functions for hardware-specific performance

"""
    analyze_hardware(results_dir::String = "results")

Analyze benchmark results by hardware characteristics.
Returns DataFrames for different hardware breakdowns.
"""
function analyze_hardware(results_dir::String = "results")
    all_results = load_all_results(results_dir)
    
    if isempty(all_results)
        @warn "No results found in $results_dir"
        return nothing
    end
    
    # Combine all system info and performance data
    combined_data = []
    
    for result in all_results
        # Load system info CSV if available
        system_csv = joinpath(result.folder, "system_info.csv")
        if isfile(system_csv)
            system_df = CSV.read(system_csv, DataFrame)
            # Add performance data
            perf_data = result.data
            successful_perf = filter(row -> row.success, perf_data)
            
            if nrow(successful_perf) > 0
                # Calculate summary statistics per algorithm
                alg_summary = combine(groupby(successful_perf, [:algorithm, :eltype]),
                                    :gflops => mean => :mean_gflops,
                                    :gflops => maximum => :max_gflops,
                                    :gflops => std => :std_gflops,
                                    nrow => :num_tests)
                
                # Add system info to each algorithm result
                for row in eachrow(alg_summary)
                    combined_row = merge(Dict(pairs(system_df[1, :])), Dict(pairs(row)))
                    combined_row[:result_folder] = basename(result.folder)
                    push!(combined_data, combined_row)
                end
            end
        end
    end
    
    if isempty(combined_data)
        @warn "No system_info.csv files found in results"
        return nothing
    end
    
    combined_df = DataFrame(combined_data)
    
    return (
        by_cpu_vendor = analyze_by_cpu_vendor(combined_df),
        by_os = analyze_by_os(combined_df),
        by_blas = analyze_by_blas(combined_df),
        by_gpu = analyze_by_gpu(combined_df),
        full_data = combined_df
    )
end

"""
    analyze_by_cpu_vendor(df::DataFrame)

Analyze performance by CPU vendor (Intel, AMD, Apple, etc.).
"""
function analyze_by_cpu_vendor(df::DataFrame)
    if !hasproperty(df, :cpu_vendor)
        @warn "cpu_vendor column not found"
        return DataFrame()
    end
    
    # Group by CPU vendor and algorithm
    summary = combine(groupby(df, [:cpu_vendor, :algorithm, :eltype]),
                     :mean_gflops => mean => :avg_gflops,
                     :mean_gflops => std => :std_gflops,
                     :max_gflops => maximum => :best_gflops,
                     nrow => :num_systems)
    
    sort!(summary, [:cpu_vendor, :avg_gflops], rev=[false, true])
    return summary
end

"""
    analyze_by_os(df::DataFrame)

Analyze performance by operating system.
"""
function analyze_by_os(df::DataFrame)
    if !hasproperty(df, :os_name)
        @warn "os_name column not found"
        return DataFrame()
    end
    
    summary = combine(groupby(df, [:os_name, :algorithm, :eltype]),
                     :mean_gflops => mean => :avg_gflops,
                     :mean_gflops => std => :std_gflops,
                     :max_gflops => maximum => :best_gflops,
                     nrow => :num_systems)
    
    sort!(summary, [:os_name, :avg_gflops], rev=[false, true])
    return summary
end

"""
    analyze_by_blas(df::DataFrame)

Analyze performance by BLAS vendor/implementation.
"""
function analyze_by_blas(df::DataFrame)
    if !hasproperty(df, :blas_vendor)
        @warn "blas_vendor column not found"
        return DataFrame()
    end
    
    summary = combine(groupby(df, [:blas_vendor, :algorithm, :eltype]),
                     :mean_gflops => mean => :avg_gflops,
                     :mean_gflops => std => :std_gflops,
                     :max_gflops => maximum => :best_gflops,
                     nrow => :num_systems)
    
    sort!(summary, [:blas_vendor, :avg_gflops], rev=[false, true])
    return summary
end

"""
    analyze_by_gpu(df::DataFrame)

Analyze performance by GPU availability and usage.
"""
function analyze_by_gpu(df::DataFrame)
    if !hasproperty(df, :cuda_available) || !hasproperty(df, :metal_available)
        @warn "GPU availability columns not found"
        return DataFrame()
    end
    
    # Create GPU category
    df_gpu = copy(df)
    df_gpu.gpu_category = map(eachrow(df_gpu)) do row
        if row.cuda_available && row.metal_available
            "CUDA+Metal"
        elseif row.cuda_available
            "CUDA"
        elseif row.metal_available
            "Metal"
        else
            "CPU-only"
        end
    end
    
    summary = combine(groupby(df_gpu, [:gpu_category, :algorithm, :eltype]),
                     :mean_gflops => mean => :avg_gflops,
                     :mean_gflops => std => :std_gflops,
                     :max_gflops => maximum => :best_gflops,
                     nrow => :num_systems)
    
    sort!(summary, [:gpu_category, :avg_gflops], rev=[false, true])
    return summary
end

"""
    get_best_algorithms(results_dir::String = "results"; by::Symbol = :cpu_vendor)

Get the best performing algorithm for each hardware category.
"""
function get_best_algorithms(results_dir::String = "results"; by::Symbol = :cpu_vendor)
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        return DataFrame()
    end
    
    if by == :cpu_vendor
        data = analysis.by_cpu_vendor
        groupcol = :cpu_vendor
    elseif by == :os
        data = analysis.by_os
        groupcol = :os_name
    elseif by == :blas
        data = analysis.by_blas
        groupcol = :blas_vendor
    elseif by == :gpu
        data = analysis.by_gpu
        groupcol = :gpu_category
    else
        error("Unknown grouping: $by. Use :cpu_vendor, :os, :blas, or :gpu")
    end
    
    # Find best algorithm for each group and element type
    best_algs = combine(groupby(data, [groupcol, :eltype])) do group_df
        best_idx = argmax(group_df.avg_gflops)
        group_df[best_idx:best_idx, :]
    end
    
    return best_algs
end

"""
    filter_by_hardware(results_dir::String = "results"; cpu_vendor=nothing, os=nothing, 
                      blas_vendor=nothing, has_cuda=nothing, has_metal=nothing)

Filter results by specific hardware characteristics.
"""
function filter_by_hardware(results_dir::String = "results"; 
                           cpu_vendor=nothing, os=nothing, blas_vendor=nothing,
                           has_cuda=nothing, has_metal=nothing)
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        return DataFrame()
    end
    
    df = analysis.full_data
    
    # Apply filters
    if cpu_vendor !== nothing
        df = filter(row -> row.cpu_vendor == cpu_vendor, df)
    end
    if os !== nothing
        df = filter(row -> row.os_name == os, df)
    end
    if blas_vendor !== nothing
        df = filter(row -> row.blas_vendor == blas_vendor, df)
    end
    if has_cuda !== nothing
        df = filter(row -> row.cuda_available == has_cuda, df)
    end
    if has_metal !== nothing
        df = filter(row -> row.metal_available == has_metal, df)
    end
    
    return df
end