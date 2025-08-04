# Comparison and utility functions

"""
    compare_systems(system1_folder::String, system2_folder::String)

Compare benchmark results between two specific systems.
"""
function compare_systems(system1_folder::String, system2_folder::String)
    result1 = load_result(system1_folder)
    result2 = load_result(system2_folder)
    
    # Get successful results for both systems
    data1 = filter(row -> row.success, result1.data)
    data2 = filter(row -> row.success, result2.data)
    
    if nrow(data1) == 0 || nrow(data2) == 0
        @warn "Insufficient successful results for comparison"
        return nothing
    end
    
    # Calculate mean performance per algorithm and element type
    summary1 = combine(groupby(data1, [:algorithm, :eltype]), :gflops => mean => :mean_gflops)
    summary2 = combine(groupby(data2, [:algorithm, :eltype]), :gflops => mean => :mean_gflops)
    
    # Join the summaries
    comparison = leftjoin(summary1, summary2, on = [:algorithm, :eltype], 
                         suffix = ["_system1", "_system2"])
    
    # Calculate performance ratios
    comparison.performance_ratio = comparison.mean_gflops_system2 ./ comparison.mean_gflops_system1
    comparison.system1_name = basename(system1_folder)
    comparison.system2_name = basename(system2_folder)
    
    # Sort by performance ratio
    sort!(comparison, :performance_ratio, rev = true)
    
    return comparison
end

"""
    get_hardware_leaderboard(results_dir::String = "results"; metric::Symbol = :max_gflops)

Get a leaderboard of the best performing systems by hardware category.
"""
function get_hardware_leaderboard(results_dir::String = "results"; metric::Symbol = :max_gflops)
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        return DataFrame()
    end
    
    df = analysis.full_data
    
    # Create leaderboard by finding best performance for each system
    leaderboard_data = []
    
    # Group by result folder (unique system)
    for folder_group in groupby(df, :result_folder)
        folder_data = folder_group
        if nrow(folder_data) > 0
            # Get the best performance for this system
            if metric == :max_gflops
                best_perf = maximum(folder_data.max_gflops)
                best_row_idx = argmax(folder_data.max_gflops)
            elseif metric == :mean_gflops
                best_perf = maximum(folder_data.mean_gflops)
                best_row_idx = argmax(folder_data.mean_gflops)
            else
                error("Unknown metric: $metric. Use :max_gflops or :mean_gflops")
            end
            
            best_row = folder_data[best_row_idx, :]
            
            push!(leaderboard_data, (
                system = best_row.result_folder,
                cpu_vendor = best_row.cpu_vendor,
                cpu_name = best_row.cpu_name,
                os_name = best_row.os_name,
                blas_vendor = best_row.blas_vendor,
                cuda_available = best_row.cuda_available,
                metal_available = best_row.metal_available,
                best_algorithm = best_row.algorithm,
                best_eltype = best_row.eltype,
                performance = best_perf,
                metric = string(metric)
            ))
        end
    end
    
    leaderboard_df = DataFrame(leaderboard_data)
    sort!(leaderboard_df, :performance, rev = true)
    
    return leaderboard_df
end

"""
    export_summary_csv(results_dir::String = "results", output_file::String = "summary.csv")

Export a comprehensive summary CSV with all system and performance data.
"""
function export_summary_csv(results_dir::String = "results", output_file::String = "summary.csv")
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        @warn "No analysis data available"
        return false
    end
    
    # Use the full combined data
    df = analysis.full_data
    
    # Add some computed columns for easier analysis
    df.gpu_available = df.cuda_available .| df.metal_available
    df.has_accelerated_blas = df.mkl_used .| df.apple_accelerate_used
    
    # Write to CSV
    CSV.write(output_file, df)
    @info "Summary exported to $output_file"
    
    return true
end

"""
    find_optimal_algorithms(results_dir::String = "results")

Find the optimal algorithm recommendations based on all available data.
"""
function find_optimal_algorithms(results_dir::String = "results")
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        return DataFrame()
    end
    
    df = analysis.full_data
    
    # Create categories based on system characteristics
    df.system_category = map(eachrow(df)) do row
        parts = String[]
        
        # CPU vendor
        push!(parts, row.cpu_vendor)
        
        # GPU availability  
        if row.cuda_available && row.metal_available
            push!(parts, "CUDA+Metal")
        elseif row.cuda_available
            push!(parts, "CUDA")
        elseif row.metal_available
            push!(parts, "Metal")
        end
        
        # BLAS
        if row.mkl_used
            push!(parts, "MKL")
        elseif row.apple_accelerate_used
            push!(parts, "Accelerate")
        end
        
        return join(parts, "_")
    end
    
    # Find best algorithm for each system category and element type
    optimal = combine(groupby(df, [:system_category, :eltype])) do group_df
        best_idx = argmax(group_df.mean_gflops)
        group_df[best_idx:best_idx, [:algorithm, :mean_gflops, :max_gflops, :num_tests]]
    end
    
    sort!(optimal, [:system_category, :eltype])
    
    return optimal
end