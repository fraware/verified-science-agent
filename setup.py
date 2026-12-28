"""Install the repository's offline benchmark corpus under VSA's own namespace."""
from setuptools import find_packages, setup

setup(
    packages=find_packages("src") + ["vsa._benchmark_data"],
    package_dir={"": "src", "vsa._benchmark_data": "benchmarks"},
)
