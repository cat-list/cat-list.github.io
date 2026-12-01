---
name: cubicalripser
title: CubicalRipser
tags:
  - lang/c++
  - lang/python
  - lang/cli
  - type/persistence
  - type/images
  - type/representative
  - type/zigzag
  - type/video
  - complex/cubical
  - repr/image
  - dist/wasserstein
  - vis/diagram
links:
  - name: Repository
    url: https://github.com/shizuo-kaji/CubicalRipser
  - name: Docs
    url: https://github.com/shizuo-kaji/CubicalRipser/blob/main/docs/README.md
  - name: PyPI
    url: https://pypi.org/project/cripser/
  - name: Paper
    url: https://arxiv.org/abs/2005.12692
---

CubicalRipser adapts [Ripser](/software/ripser.html) to cubical complexes, computing persistent homology of 1D time series, 2D images and 3D/4D volumes with coefficients in F₂.
It ships C++ command-line programs and a Python package.

Features:
* V- and T-constructions of the cubical filtration
* Locations of the cells that create and destroy each class, and optional representative cycles
* Zigzag persistence of time-varying binary masks, such as segmented videos or time-lapse data
* Persistence diagram plots, persistence images and conversion to GUDHI diagrams
* PyTorch integration for differentiable persistent homology, and Wasserstein distances between diagrams

The Python package can be installed with
```
pip install cripser
```
