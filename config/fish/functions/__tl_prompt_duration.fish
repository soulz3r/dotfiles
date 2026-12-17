# 1h 4m, 3m 12s, 7s.
function __tl_prompt_duration -a ms
    set -l s (math --scale=0 "floor($ms / 1000)")
    if test $s -ge 3600
        printf '%dh %dm' (math --scale=0 "floor($s / 3600)") (math --scale=0 "floor($s % 3600 / 60)")
    else if test $s -ge 60
        printf '%dm %ds' (math --scale=0 "floor($s / 60)") (math "$s % 60")
    else
        printf '%ds' $s
    end
end
