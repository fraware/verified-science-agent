"""Install the repository's offline benchmark corpus under VSA's own namespace."""

from setuptools import find_packages, setup

setup(
    packages=find_packages("src") + [
        "vsa._benchmark_data",
        "vsa._benchmark_data.fixtures",
        "vsa._benchmark_data.fixtures.dev",
        "vsa._benchmark_data.fixtures.holdout",
        "vsa._table1",
        "vsa.domain_packs.clinical_genetics",
        "vsa.domain_packs.materials",
    ],
    package_dir={
        "": "src",
        "vsa._benchmark_data": "benchmarks",
        "vsa._table1": "research/uncertainty/table1",
    },
)
