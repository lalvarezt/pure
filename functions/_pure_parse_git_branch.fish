function _pure_parse_git_branch --description "Parse current Git branch name"
    _pure_git symbolic-ref --quiet --short HEAD 2>/dev/null
    or _pure_git rev-parse --short HEAD 2>/dev/null
end
