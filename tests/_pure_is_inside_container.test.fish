source (status dirname)/fixtures/constants.fish
source (status dirname)/mocks/spectra.fish
source (status dirname)/../functions/_pure_is_inside_container.fish
source (status dirname)/../functions/_pure_detect_container_by_pid_method.fish
source (status dirname)/../functions/_pure_detect_container_by_cgroup_method.fish
# @echo (_print_filename (status filename))


# echo "SYSTEM CONTAINER: $container"
function before_all
    _purge_configs
    _disable_colors

    set --global cgroup_namespace (mktemp)
    echo '0::/docker/test' >$cgroup_namespace
end
before_all

function before_each
    set --global container ""
    _clean_all_mocks
    _clean_all_spy_calls
end

function after_all
    rm -f $cgroup_namespace
    set --erase cgroup_namespace
end

before_each
@test "pure_enable_container_detection: feature is disabled" (
    set --universal pure_enable_container_detection false
    _spy _pure_detect_container_by_cgroup_method

    _pure_is_inside_container $cgroup_namespace

    _has_called _pure_detect_container_by_cgroup_method
) $status -eq $FAILURE

before_each
@test "pure_enable_container_detection: enabled without calling uname" (
    set --universal pure_enable_container_detection true
    _spy uname

    _pure_is_inside_container $cgroup_namespace

    _has_called uname
) $status -eq $FAILURE

before_each
@test "_pure_is_inside_container: Docker cgroup identifies a container" (
    set --universal pure_enable_container_detection true
    _mock_exit_status _pure_detect_container_by_pid_method $FAILURE

    _pure_is_inside_container $cgroup_namespace
) $status -eq $SUCCESS

before_each
if test (command uname -s) = Darwin # macos
    @test "_pure_is_inside_container: false for Github Action on MacOS" (
        set --universal pure_enable_container_detection true

        _pure_is_inside_container
    ) $status -eq $FAILURE
end

before_each
@test "_pure_is_inside_container: detect with $container variable" (
    set --universal pure_enable_container_detection true
    set --global container "fake"

    _pure_is_inside_container
) $status -eq $SUCCESS

before_each
@test "_pure_is_inside_container: returns false as default behavior" (
    set --universal pure_enable_container_detection false

    _pure_is_inside_container
) $status -eq $FAILURE

before_each
if test (command uname -s) = Linux
    @test "_pure_is_inside_container: detect with pid method" (
        set --universal pure_enable_container_detection true
        _mock_exit_status _pure_detect_container_by_cgroup_method $FAILURE
        _spy _pure_detect_container_by_pid_method

        _pure_is_inside_container $cgroup_namespace

        _has_called _pure_detect_container_by_pid_method
    ) $status -eq $SUCCESS
end

before_each
if test (command uname -s) = Linux
    @test "_pure_is_inside_container: detect with cgroup method" (
        set --universal pure_enable_container_detection true
        _spy _pure_detect_container_by_cgroup_method

        _pure_is_inside_container $cgroup_namespace
        _has_called _pure_detect_container_by_cgroup_method
    ) $status -eq $SUCCESS
end


after_all
