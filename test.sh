#!/bin/bash

docker build -t test:1 . && docker run --rm -p 8888:8888 test:1