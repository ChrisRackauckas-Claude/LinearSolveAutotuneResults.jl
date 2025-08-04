module LinearSolveAutotuneResults

using CSV, DataFrames, JSON3, Plots, Statistics, Dates, LinearSolve, LinearAlgebra

export load_result, load_all_results, analyze_hardware, create_global_plots, 
       compare_systems, get_best_algorithms, filter_by_hardware,
       get_result_summary, get_hardware_leaderboard, export_summary_csv,
       find_optimal_algorithms, recreate_result_plots, save_global_plots

include("loading.jl")
include("analysis.jl")
include("plotting.jl")
include("comparison.jl")

end