#!/bin/bash
set -e

# No parameters required for component tests
export TESTING_ENV='component'
exec pipenv run behave 