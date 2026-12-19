@testset "plotlist no ambiguity (#4038)" begin
    f = plotlist([Makie.SpecApi.Scatter(1:10)])
    Makie.colorbuffer(f; backend = CairoMakie)
    plotlist!([Makie.SpecApi.Scatter(1:10)])
end

@testset "multicolor line clipping (#4313)" begin
    fig, ax, p = contour(rand(20, 20))
    xlims!(ax, 0, 10)
    Makie.colorbuffer(fig; backend = CairoMakie)
end

@testset "scatter with all points clipped (#XXXX)" begin
    fig = Figure()
    ax = Axis3(fig[1, 1])
    # all points outside the clip volume -> unclipped_indices is empty
    scatter!(ax, [0.5, 0.5], [0.5, 0.5], [-10.0, -10.0])
    limits!(ax, 0, 1, 0, 1, 0, 1)
    Makie.colorbuffer(fig; backend = CairoMakie)
    # broadcast_foreach_index returns without error on empty indices
    @test Makie.broadcast_foreach_index((args...) -> error("unreachable"), UInt32[], 1:3, 1:3) === nothing
end

@testset "Float64 normals #5797" begin
    m = normal_mesh(Sphere(Point3f(0), 1.0f0), normaltype = Vec3d)
    f, a, p = mesh(m)
    @assert eltype(p.normals[]) === Vec3d
    colorbuffer(f) # should not error
end

@testset "one linewidth per segment in linesegments, vlines and hlines" begin
    # `linewidth` with one entry per segment must be expanded to one entry per point
    # (Makie's `uniform_linewidth`) before it reaches `draw_multi_segments`
    widths = Float32[1, 4, 8]
    for linestyle in (nothing, :dash)
        f = Figure(size = (90, 60), figure_padding = 0)
        ax = Axis(f[1, 1])
        hidedecorations!(ax)
        hidespines!(ax)
        vlines!(ax, [1.0, 2.0, 3.0]; linewidth = widths, linestyle, color = :black)
        hlines!(ax, [1.0, 2.0, 3.0]; linewidth = widths, linestyle, color = :black)
        linesegments!(ax, Point2f[(0, 0), (1, 1), (1, 0), (2, 1), (2, 0), (3, 1)]; linewidth = widths, linestyle)
        limits!(ax, 0, 4, 0, 4)
        Makie.colorbuffer(f; backend = CairoMakie)
    end
    # the widths reach the image, exactly as when the same widths are given per point,
    # and the middle of a wider line covers more pixels
    function hlines_image(linewidth)
        f = Figure(size = (40, 120), figure_padding = 0)
        ax = Axis(f[1, 1])
        hidedecorations!(ax)
        hidespines!(ax)
        hlines!(ax, [1.0, 2.0, 3.0]; linewidth, color = :black)
        limits!(ax, 0, 1, 0, 4)
        return Makie.colorbuffer(f; backend = CairoMakie, px_per_unit = 1)
    end
    img = hlines_image(widths)
    @test img == hlines_image(repeat(widths, inner = 2))
    column = img[:, size(img, 2) ÷ 2]
    covered = [count(c -> Makie.Colors.gray(Makie.Colors.Gray(c)) < 0.5, column[rows]) for rows in (76:105, 46:75, 16:45)]
    @test covered[1] < covered[2] < covered[3]
end

@testset "arrows2d with Cycled colors (#5913)" begin
    points = [Point2f(0, 0), Point2f(0, 0.5)]
    directions = [Vec2f(1, 0.2), Vec2f(0.8, -0.1)]

    fig, ax, p = arrows2d(points, directions, color = Cycled(1))
    cpalette = ax.scene.theme.palette[:color][]
    Makie.colorbuffer(fig; backend = CairoMakie)
    @test p.calculated_shaftcolor[] == cpalette[1]
    @test p.calculated_tipcolor[] == cpalette[1]

    fig, ax, p = arrows2d(
        points, directions,
        color = :black, tailcolor = Cycled(3), shaftcolor = Cycled(1), tipcolor = Cycled(2)
    )
    Makie.colorbuffer(fig; backend = CairoMakie)
    @test p.calculated_tailcolor[] == cpalette[3]
    @test p.calculated_shaftcolor[] == cpalette[1]
    @test p.calculated_tipcolor[] == cpalette[2]
end
