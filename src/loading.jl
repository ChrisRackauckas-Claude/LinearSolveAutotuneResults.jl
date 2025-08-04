# Loading functions for benchmark results

"""
    load_result(result_folder::String)

Load a single benchmark result from a result folder.
Returns a named tuple with (data, metadata, plots_info).
"""
function load_result(result_folder::String)
    if !isdir(result_folder)
        error("Result folder not found: $result_folder")
    end
    
    # Load CSV data
    csv_file = joinpath(result_folder, "results.csv")
    if !isfile(csv_file)
        error("results.csv not found in $result_folder")
    end
    data = CSV.read(csv_file, DataFrame)
    
    # Load metadata
    metadata_file = joinpath(result_folder, "README.md")
    metadata = ""
    if isfile(metadata_file)
        metadata = read(metadata_file, String)
    end
    
    # Load project info
    project_file = joinpath(result_folder, "Project.toml")
    project_info = Dict()
    if isfile(project_file)
        try
            # Simple TOML parsing for version info
            project_content = read(project_file, String)
            project_info["content"] = project_content
        catch
            @warn "Could not parse Project.toml in $result_folder"
        end
    end
    
    # Check for plot files
    plot_files = String[]
    for file in readdir(result_folder)
        if endswith(file, ".png")
            push!(plot_files, joinpath(result_folder, file))
        end
    end
    
    return (
        data = data,
        metadata = metadata,
        project_info = project_info,
        plot_files = plot_files,
        folder = result_folder
    )
end

"""
    load_all_results(results_dir::String = "results")

Load all benchmark results from the results directory.
Returns a vector of result tuples.
"""
function load_all_results(results_dir::String = "results")
    if !isdir(results_dir)
        @warn "Results directory not found: $results_dir"
        return []
    end
    
    results = []
    for folder in readdir(results_dir)
        folder_path = joinpath(results_dir, folder)
        if isdir(folder_path)
            try
                result = load_result(folder_path)
                push!(results, result)
            catch e
                @warn "Failed to load result from $folder_path: $e"
            end
        end
    end
    
    return results
end

"""
    get_result_summary(results_dir::String = "results")

Get a summary DataFrame of all results with key system information.
"""
function get_result_summary(results_dir::String = "results")
    all_results = load_all_results(results_dir)
    
    if isempty(all_results)
        return DataFrame()
    end
    
    summary_data = []
    
    for result in all_results
        # Extract system info from metadata
        metadata = result.metadata
        folder_name = basename(result.folder)
        
        # Parse basic info (this could be made more robust)
        julia_version = ""
        os = ""
        cpu = ""
        cores = ""
        
        # Simple regex parsing of the README metadata
        for line in split(metadata, "\n")
            if contains(line, "Julia Version")
                julia_version = strip(split(line, ":")[end])
            elseif contains(line, "**OS**")
                os = strip(split(line, ":")[end])
            elseif contains(line, "**CPU**")
                cpu = strip(split(line, ":")[end])
            elseif contains(line, "**Cores**")
                cores = strip(split(line, ":")[end])
            end
        end
        
        # Count algorithms and tests
        data = result.data
        num_algorithms = length(unique(data.algorithm))
        num_tests = nrow(data)
        successful_tests = sum(data.success)
        
        push!(summary_data, (
            folder = folder_name,
            julia_version = julia_version,
            os = os,
            cpu = cpu,
            cores = cores,
            num_algorithms = num_algorithms,
            total_tests = num_tests,
            successful_tests = successful_tests,
            success_rate = round(successful_tests / num_tests * 100, digits=1)
        ))
    end
    
    return DataFrame(summary_data)
end