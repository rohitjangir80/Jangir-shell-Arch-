#!/usr/bin/env bash
# A resume can arrive before Hyprland has restored the outputs and keyboard seat.
# Never simulate input or change the session lock state.
display_ready=false
for delay in 0 0.25 0.6 1.2; do
    sleep "$delay"
    if [[ $display_ready == false ]]; then
        if timeout 1s hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })' >/dev/null; then
            display_ready=true
        fi
    fi
    state=$(timeout 1s hyprctl -j locked | jq -r '.locked')
    if [[ $state == false && $display_ready == true ]]; then
        exit 0
    fi
    if [[ $state == true ]]; then
        timeout 1s qs -c jangir-Shell ipc call lock focus
    fi
done
