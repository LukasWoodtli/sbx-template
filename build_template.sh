#!/usr/bin/env sh

set -eu


readonly template_tag="$(date -I)"
readonly template_name="gardena-lw-claude"
readonly template_name_tag="${template_name}:${template_tag}"
readonly template_name_tag_latest="${template_name}:latest"
readonly tar_name="${template_name}.tar"
readonly tar_name_latest="${template_name}_latest.tar"

docker build -t ${template_name_tag} -t "${template_name_tag_latest}" .
docker image save ${template_name_tag} -o ${tar_name}
docker image save ${template_name_tag_latest} -o ${tar_name_latest}

sbx template load ${tar_name}
sbx template load ${tar_name_latest}
 
echo Run the following command to start a sandbox with the template:
echo "sbx run --template "${template_name_tag_latest}" claude <path> [<path> ...]"
