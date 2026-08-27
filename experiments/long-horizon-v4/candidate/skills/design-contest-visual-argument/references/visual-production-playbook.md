# Publication visual production playbook

Use this playbook when formal figure production begins. The governing sequence is:

`reader decision → frozen scientific underlay → argument-bearing selection → editable visual composition → final-size rendering → caption/text integration`

It is not a figure quota or a fixed visual theme.

## Choose form by the relation to reveal

| Relation | Preferred forms |
| --- | --- |
| scene, geometry, coordinate system, boundary condition | annotated schematic, plan/section view, exact SVG/TikZ/Asymptote |
| sequence, state transition, coupled questions | compact mechanism or dependency diagram with semantically defined arrows |
| comparison across candidates or conditions | aligned dot/line/bar plot; small multiples when scales differ |
| continuous response, threshold or sensitivity | curve with marked regimes/thresholds and uncertainty where supported |
| fit or prediction quality | observation–prediction view paired with residual/calibration evidence |
| search, profile, basin or Pareto structure | profile/heatmap/Pareto plot with feasible or adopted region identified |
| exact answer values | table, optionally paired with a shape-revealing plot |

Avoid pie/radar charts, pseudo-3D bars, generic icon flows, decorative gradients and dashboard panels unless the scientific relation uniquely calls for them.

## Construct a scientific schematic

Start from the paper's real nouns and relations: object boundary, actors, coordinate axes, direction, scale relation, event time and controlled variable. Draw only relations used by the model. Label directly where possible; use a legend only when repeated encodings need it. Mark “示意图/非按比例” when necessary. Arrows must mean movement, force, information or causal/algorithmic dependency—not generic progression. A background scene figure is worthwhile when it lets a judge understand the geometry, mechanism or multi-stage relation faster than prose and equations alone.

## Quantitative graphic defaults

- Use the project asset `assets/cumcm-paper.mplstyle` as a starting point, then adapt to the actual journal/page size and CJK font availability.
- Build at intended final width: roughly single-column/half-page or full text width. Check font and line weight after insertion into the PDF.
- Prefer direct labels for a few series. If a legend is necessary, keep it out of the data region when practical.
- Use color-vision-safe hues plus line style/marker redundancy. Confirm grayscale separation for comparisons that may be printed monochrome.
- Keep grid lines subordinate, axes and units explicit, decimals consistent with scientific precision, and tick density low enough to read.
- Show raw or native structure when available; disclose aggregation and do not smooth away failures.
- For multi-panel evidence, share axes when comparisons require it and use panel letters only when the text/caption refers to them.

The style asset intentionally avoids a hard-coded Chinese font because availability differs by machine. Set a verified CJK family in the plotting script and keep minus signs correct. Save vector PDF/SVG for lines/text and a 300 dpi PNG preview; rasterize only genuinely dense layers.

## Caption and page integration

A caption identifies the object, conditions, encoding and the scientific result visible in the figure. It does not expose hashes, routes, audit states or instructions to the reader. The nearby paragraph must explain why the visible relation changes a model choice or answer; do not merely repeat the caption. Every accepted figure must be cited in the text, and every citation must point to the intended version.

The Integrator, not the Visual Lead, treats insertion as a three-part argument:

1. **Lead-in:** the body names the scientific relation that remains difficult to judge and introduces `图~\ref{fig:...}` before the visual is needed.
2. **Figure and caption:** the canvas shows the relation; the LaTeX caption states the object/condition, encoding and directly visible result without a figure number or author-workbench language.
3. **Interpretation:** the following prose names the visible pattern and states what it changes in the derivation, model choice, parameter decision, adopted scheme or practical answer.

The Visual Lead supplies only the asset, scientific semantics and page constraints needed for that decision; it does not draft the lead-in or interpretation. The Integrator owns the canonical `figure` environment, final asset path, `\caption`, `\label` and first/next prose. Use a domain-based filename and stable label rather than question numbers or revision counters. Prefer normal `[htbp]` placement and revise width or paragraph order when the float separates evidence from its interpretation; do not force every figure with `[H]`. At section boundaries, verify that a float has not migrated into a scientifically unrelated chapter.

The SVG/PDF canvas is not a miniature report page. Keep the paper's figure number, formal caption, section-style title, subtitle and prose conclusion outside the graphic unless a short in-figure heading is required to distinguish scientific panels. A full-width banner, explanatory slogan, dashboard card or duplicated caption usually signals that page composition has leaked into the scientific figure. Judge the graphic at its actual insertion size inside a representative paper page, not as a large standalone PNG.

For networks and routes, check path traceability rather than only node alignment. A secondary path that cannot be followed without backtracking through crossings has failed even if all source edges are present. Prefer an argument-bearing subgraph, direct labels, restrained bends and explicit visual separation; use overview-plus-focus panels when completeness and readability cannot coexist in one plane.

## Tool routing

- Matplotlib is the deterministic default for quantitative evidence. Its native style system is sufficient; SciencePlots may inspire conventions but is not a required dependency.
- Seaborn palettes and ColorBrewer are references for categorical/sequential/diverging color choice, not permission to decorate.
- Financial Times Visual Vocabulary is useful for matching relation to chart family, not a scientific authority.
- TikZ/PGF or deterministic SVG suits exact 2-D mechanisms; Asymptote suits genuinely spatial mathematical geometry.
- A network with meaningful node coordinates, quantitative edge values or a physical embedding stays in NetworkX/Matplotlib so the scientific coordinate and encoding remain explicit. A coordinate-free directed hierarchy or topology that requires rank, clustering and crossing control routes to Graphviz DOT. Both routes produce a scientific underlay. Before publication, remove non-argument nodes and labels, establish a deliberate reading order and visual hierarchy, resolve crossings, and rebuild/refine an editable SVG in Inkscape. Tool-native output is not a formal figure merely because it is vector.
- A spatial conclusion about region, proximity, route or coverage routes to GeoPandas/Shapely with an explicit CRS. Compute metric distance, area and buffers in a suitable projected CRS; never treat longitude/latitude degrees as metres. Preserve the boundary/point source, license, CRS and transformation. Treat the result as a scientific map layer: the Visual Lead still chooses geographic extent, hierarchy, annotation, palette, scale, legend and contextual objects, then composes an editable publication map. Use QGIS only when complex cartographic editing, raster processing or external layer management is genuinely required; installing it does not replace composition.
- Inkscape may refine any preserved deterministic SVG. Image generation is not valid for evidence, exact geometry, equations or result figures.

Open references:

- Matplotlib style customization: <https://matplotlib.org/stable/users/explain/customizing.html>
- Matplotlib colormap guidance: <https://matplotlib.org/stable/users/explain/colors/colormaps.html>
- Seaborn color palettes: <https://seaborn.pydata.org/tutorial/color_palettes.html>
- ColorBrewer: <https://colorbrewer2.org/>
- FT Visual Vocabulary: <https://github.com/Financial-Times/chart-doctor/blob/main/visual-vocabulary/README.md>
- SciencePlots: <https://github.com/garrettj403/SciencePlots>
