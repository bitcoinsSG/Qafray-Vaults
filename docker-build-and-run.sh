#!/bin/bash
docker build --progress=plain -t qafray-vault .
./qafray-vault.sh
cat ./pqc-data/mykey.pub
