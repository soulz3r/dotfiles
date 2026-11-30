# Android integrations. This module is inert outside Termux.
set -l __fish_termux_detected false

if set -q TERMUX_VERSION
    set __fish_termux_detected true
end

if set -q PREFIX; and string match -q '*com.termux/files/usr' -- "$PREFIX"
    set __fish_termux_detected true
end

if test "$__fish_termux_detected" = true
    # Clipboard: tclip copies arguments, or reads piped stdin.
    if command -q termux-clipboard-set
        function tclip --description "Copy text to the Android clipboard"
            if test (count $argv) -gt 0
                printf "%s\n" (string join " " -- $argv) | command termux-clipboard-set
            else if isatty stdin
                printf "Usage: tclip <text> or command | tclip\n" >&2
                return 2
            else
                command termux-clipboard-set
            end
        end
    end

    if command -q termux-clipboard-get
        function tpaste --description "Print the Android clipboard"
            command termux-clipboard-get
        end
    end

    if command -q termux-open
        function topen --description "Open a file with an Android app"
            if test (count $argv) -eq 0
                printf "Usage: topen <file> [file ...]\n" >&2
                return 2
            end
            command termux-open $argv
        end
    end

    if command -q termux-open-url
        function turl --description "Open a URL with an Android app"
            if test (count $argv) -eq 0
                printf "Usage: turl <url>\n" >&2
                return 2
            end
            command termux-open-url $argv
        end
    end

    if command -q termux-share
        function tshare --description "Share files through Android's share sheet"
            if test (count $argv) -eq 0
                printf "Usage: tshare <file> [file ...]\n" >&2
                return 2
            end
            command termux-share $argv
        end
    end

    if command -q termux-toast
        function ttoast --description "Show an Android toast"
            if test (count $argv) -gt 0
                command termux-toast $argv
            else
                command termux-toast "Termux is ready"
            end
        end
    end

    if command -q termux-notification
        function tnotify --description "Send an Android notification"
            set -l message (string join " " -- $argv)
            if test -z "$message"
                set message "Your Termux task has finished."
            end
            command termux-notification --title "Termux" --content "$message" --priority low
        end

        # Notify only after genuinely long foreground commands. Keep command
        # arguments out of notifications so paths and secrets are not exposed.
        function __termux_notify_long_job --on-event fish_postexec
            set -l exit_code $status
            if not set -q CMD_DURATION
                return
            end
            if test "$CMD_DURATION" -lt 15000
                return
            end

            set -l seconds (math "round($CMD_DURATION / 1000)")
            set -l result "Task finished in {$seconds}s (exit {$exit_code})."
            # Notifications are best-effort: never make a completed foreground
            # command wait for Android's notification service to respond.
            command termux-notification --id 731 --title "Termux task complete" --content "$result" --priority low \
                >/dev/null 2>&1 </dev/null &
        end
    end

    if command -q termux-vibrate
        function tvibrate --description "Give a short Android haptic pulse"
            if test (count $argv) -gt 1
                printf "Usage: tvibrate [milliseconds: 0-5000]\n" >&2
                return 2
            end
            set -l duration 70
            if test (count $argv) -eq 1
                set duration $argv[1]
            end
            if not string match -rq '^[0-9]+$' -- "$duration"; or test "$duration" -gt 5000
                printf "tvibrate: duration must be an integer from 0 to 5000\n" >&2
                return 2
            end
            command termux-vibrate -d "$duration"
        end
    end

    if command -q termux-wake-lock
        function tawake --description "Keep Android awake during long jobs"
            command termux-wake-lock
            and printf "Wake lock enabled. Remember to run tasleep when finished.\n"
        end
    end

    if command -q termux-wake-unlock
        function tasleep --description "Release the Termux wake lock"
            command termux-wake-unlock
        end
    end

    if command -q termux-battery-status
        function tbattery --description "Show Android battery status"
            if command -q jq
                command termux-battery-status | jq
            else
                command termux-battery-status
            end
        end
    end

    if command -q termux-wifi-connectioninfo
        function twifi --description "Show current Wi-Fi connection details"
            if command -q jq
                command termux-wifi-connectioninfo | jq
            else
                command termux-wifi-connectioninfo
            end
        end
    end

    if command -q termux-tts-speak
        function tspeak --description "Read text aloud using Android text-to-speech"
            if test (count $argv) -eq 0
                printf "Usage: tspeak <text>\n" >&2
                return 2
            end
            command termux-tts-speak (string join " " -- $argv)
        end
    end

    if command -q termux-volume
        function tvolume --description "Inspect or change Android audio volume"
            command termux-volume $argv
        end
    end

    if command -q termux-brightness
        function tbrightness --description "Adjust Android screen brightness"
            if test (count $argv) -ne 1; or not string match -rq '^[0-9]+$' -- "$argv[1]"
                printf "Usage: tbrightness <0-255>\n" >&2
                return 2
            end
            if test "$argv[1]" -gt 255
                printf "tbrightness: brightness must be between 0 and 255\n" >&2
                return 2
            end
            command termux-brightness "$argv[1]"
        end
    end

    if command -q termux-torch
        function ttorch --description "Toggle the Android flashlight"
            if test (count $argv) -ne 1
                printf "Usage: ttorch <on|off>\n" >&2
                return 2
            end
            switch "$argv[1]"
                case on off
                    command termux-torch "$argv[1]"
                case '*'
                    printf "ttorch: expected 'on' or 'off'\n" >&2
                    return 2
            end
        end
    end

    if command -q termux-download
        function tdownload --description "Download a URL using Android's download manager"
            if test (count $argv) -eq 0
                printf "Usage: tdownload <url>\n" >&2
                return 2
            end
            command termux-download $argv
        end
    end

    if command -q termux-media-player
        function tmedia --description "Control the Termux media player"
            if test (count $argv) -eq 0
                printf "Usage: tmedia <play|stop|info> [file]\n" >&2
                return 2
            end
            command termux-media-player $argv
        end
    end

    if command -q termux-setup-storage
        function tstorage --description "Grant Termux access to shared Android storage"
            command termux-setup-storage
        end
    end

    if command -q termux-info
        function tinfo --description "Show Termux environment information"
            command termux-info
        end
    end

    # A quick reminder of the Android integrations available on this device.
    function tapi --description "List available Termux:API commands"
        for tool in termux-clipboard-get termux-clipboard-set termux-notification termux-toast termux-vibrate termux-wake-lock termux-battery-status termux-wifi-connectioninfo termux-tts-speak termux-open termux-open-url termux-share termux-volume termux-brightness termux-torch termux-download termux-media-player
            if command -q $tool
                printf "\e[38;5;108m●\e[0m %s\n" $tool
            else
                printf "\e[38;5;245m○\e[0m %s\n" $tool
            end
        end
    end
end

set -e __fish_termux_detected
