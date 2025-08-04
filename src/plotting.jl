# Plotting functions for benchmark results

"""
    create_global_plots(results_dir::String = "results")

Create comprehensive plots showing global performance trends across different hardware.
"""
function create_global_plots(results_dir::String = "results")
    analysis = analyze_hardware(results_dir)
    if analysis === nothing
        @warn "No analysis data available"
        return nothing
    end
    
    plots_dict = Dict()
    
    # Plot by CPU vendor
    if nrow(analysis.by_cpu_vendor) > 0
        plots_dict[:cpu_vendor] = plot_by_cpu_vendor(analysis.by_cpu_vendor)
    end
    
    # Plot by OS
    if nrow(analysis.by_os) > 0
        plots_dict[:os] = plot_by_os(analysis.by_os)
    end
    
    # Plot by BLAS vendor
    if nrow(analysis.by_blas) > 0
        plots_dict[:blas] = plot_by_blas(analysis.by_blas)
    end
    
    # Plot by GPU availability
    if nrow(analysis.by_gpu) > 0
        plots_dict[:gpu] = plot_by_gpu(analysis.by_gpu)
    end
    
    return plots_dict
end

"""
    plot_by_cpu_vendor(df::DataFrame)

Create plots showing performance by CPU vendor.
"""
function plot_by_cpu_vendor(df::DataFrame)
    # Filter to top algorithms for readability
    top_algs = combine(groupby(df, :algorithm), :avg_gflops => mean => :overall_avg)
    sort!(top_algs, :overall_avg, rev=true)
    top_5_algs = top_algs.algorithm[1:min(5, nrow(top_algs))]
    
    df_filtered = filter(row -> row.algorithm in top_5_algs, df)
    
    # Create separate plots for each element type
    plots_by_eltype = Dict()
    
    for eltype in unique(df_filtered.eltype)
        df_eltype = filter(row -> row.eltype == eltype, df_filtered)
        
        if nrow(df_eltype) > 0
            p = Plots.groupedbar(
                df_eltype.cpu_vendor, df_eltype.avg_gflops,
                group = df_eltype.algorithm,
                title = "Performance by CPU Vendor ($eltype)",
                xlabel = "CPU Vendor",
                ylabel = "Average GFLOPs",
                legend = :topright,
                size = (800, 600)
            )
            plots_by_eltype[eltype] = p
        end
    end
    
    return plots_by_eltype
end

"""
    plot_by_os(df::DataFrame)

Create plots showing performance by operating system.
"""
function plot_by_os(df::DataFrame)
    # Filter to top algorithms
    top_algs = combine(groupby(df, :algorithm), :avg_gflops => mean => :overall_avg)
    sort!(top_algs, :overall_avg, rev=true)
    top_5_algs = top_algs.algorithm[1:min(5, nrow(top_algs))]
    
    df_filtered = filter(row -> row.algorithm in top_5_algs, df)
    
    plots_by_eltype = Dict()
    
    for eltype in unique(df_filtered.eltype)
        df_eltype = filter(row -> row.eltype == eltype, df_filtered)
        
        if nrow(df_eltype) > 0
            p = Plots.groupedbar(
                df_eltype.os_name, df_eltype.avg_gflops,
                group = df_eltype.algorithm,
                title = "Performance by Operating System ($eltype)",
                xlabel = "Operating System",
                ylabel = "Average GFLOPs",
                legend = :topright,
                size = (800, 600)
            )
            plots_by_eltype[eltype] = p
        end
    end
    
    return plots_by_eltype
end

"""
    plot_by_blas(df::DataFrame)

Create plots showing performance by BLAS vendor.
"""
function plot_by_blas(df::DataFrame)
    top_algs = combine(groupby(df, :algorithm), :avg_gflops => mean => :overall_avg)
    sort!(top_algs, :overall_avg, rev=true)
    top_5_algs = top_algs.algorithm[1:min(5, nrow(top_algs))]
    
    df_filtered = filter(row -> row.algorithm in top_5_algs, df)
    
    plots_by_eltype = Dict()
    
    for eltype in unique(df_filtered.eltype)
        df_eltype = filter(row -> row.eltype == eltype, df_filtered)
        
        if nrow(df_eltype) > 0
            p = Plots.groupedbar(
                df_eltype.blas_vendor, df_eltype.avg_gflops,
                group = df_eltype.algorithm,
                title = "Performance by BLAS Vendor ($eltype)",
                xlabel = "BLAS Vendor",
                ylabel = "Average GFLOPs",
                legend = :topright,
                size = (800, 600),
                xrotation = 45
            )
            plots_by_eltype[eltype] = p
        end
    end
    
    return plots_by_eltype
end

"""
    plot_by_gpu(df::DataFrame)

Create plots showing performance by GPU availability.
"""
function plot_by_gpu(df::DataFrame)
    top_algs = combine(groupby(df, :algorithm), :avg_gflops => mean => :overall_avg)
    sort!(top_algs, :overall_avg, rev=true)
    top_5_algs = top_algs.algorithm[1:min(5, nrow(top_algs))]
    
    df_filtered = filter(row -> row.algorithm in top_5_algs, df)
    
    plots_by_eltype = Dict()
    
    for eltype in unique(df_filtered.eltype)
        df_eltype = filter(row -> row.eltype == eltype, df_filtered)
        
        if nrow(df_eltype) > 0
            p = Plots.groupedbar(
                df_eltype.gpu_category, df_eltype.avg_gflops,
                group = df_eltype.algorithm,
                title = "Performance by GPU Availability ($eltype)",
                xlabel = "GPU Category",
                ylabel = "Average GFLOPs",
                legend = :topright,
                size = (800, 600)
            )
            plots_by_eltype[eltype] = p
        end
    end
    
    return plots_by_eltype
end

"""
    recreate_result_plots(result_folder::String)

Recreate the original benchmark plots from a specific result folder.
"""
function recreate_result_plots(result_folder::String)
    result = load_result(result_folder)
    data = result.data
    
    successful_data = filter(row -> row.success, data)
    if nrow(successful_data) == 0
        @warn "No successful results in $result_folder"
        return nothing
    end
    
    plots_by_eltype = Dict()
    
    for eltype in unique(successful_data.eltype)
        eltype_data = filter(row -> row.eltype == eltype, successful_data)
        
        if nrow(eltype_data) > 0
            p = Plots.plot(
                title = "LinearSolve.jl LU Factorization Benchmark ($eltype)",
                xlabel = "Matrix Size",
                ylabel = "Performance (GFLOPs)",
                legend = :topleft,
                size = (800, 600)
            )
            
            for alg in unique(eltype_data.algorithm)
                alg_data = filter(row -> row.algorithm == alg, eltype_data)
                sort!(alg_data, :size)
                
                Plots.plot!(p, alg_data.size, alg_data.gflops, 
                           label = alg, marker = :circle, linewidth = 2)
            end
            
            plots_by_eltype[eltype] = p
        end
    end
    
    return plots_by_eltype
end

"""
    save_global_plots(plots_dict::Dict, output_dir::String = "plots")

Save global analysis plots to disk.
"""
function save_global_plots(plots_dict::Dict, output_dir::String = "plots")
    if !isdir(output_dir)
        mkpath(output_dir)
    end
    
    saved_files = String[]
    
    for (category, category_plots) in plots_dict
        if isa(category_plots, Dict)
            # Multiple plots by element type
            for (eltype, plot) in category_plots
                filename_base = "global_$(category)_$(eltype)"
                png_file = joinpath(output_dir, "$(filename_base).png")
                pdf_file = joinpath(output_dir, "$(filename_base).pdf")
                
                Plots.savefig(plot, png_file)
                Plots.savefig(plot, pdf_file)
                
                push!(saved_files, png_file, pdf_file)
            end
        else
            # Single plot
            filename_base = "global_$(category)"
            png_file = joinpath(output_dir, "$(filename_base).png")
            pdf_file = joinpath(output_dir, "$(filename_base).pdf")
            
            Plots.savefig(category_plots, png_file)
            Plots.savefig(category_plots, pdf_file)
            
            push!(saved_files, png_file, pdf_file)
        end
    end
    
    return saved_files
end