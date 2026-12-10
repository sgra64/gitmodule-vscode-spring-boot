# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# VSCode Code-Runner launch script
# usage:
#  - code-runner.sh [--run]
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# 
function build_classpath() {
    # fetch CLASSPATH from cache file, build if not present
    [ ! -f target/.classpath ] && echo "creating target/.classpath" &&
        mvn -q dependency:build-classpath -Dmdep.outputFile="target/.classpath" &&
        SEP=$(sed -n '/;/h; ${x; /;/ s/.*/;/p; t; s/.*/:/p}' target/.classpath) &&
        echo "${SEP}target/classes" >> target/.classpath
    # 
    export CLASSPATH="$( < target/.classpath)"
}

function build_mainclass() {
    echo "creating target/.main-class, scanning for class with main() function... "
    grep -rl --include='*.java' -E 'public\s+(static\s+final\s+|final\s+static\s+|static\s+)?void\s+main\s*\(' . \
        | sed -e 's|^\./src/main/java/||; s|\.java$||; s|/|.|g' > target/.main-class
    echo "  --> $(cat target/.main-class)"
}

function compile() {
    build_classpath
    # collect .java source files to compile
    SRC=($(find src/main/java -name '*.java' -not -name '*temp*.java'))
    echo "compiling ${#SRC[@]} source files... "
    javac -cp $CLASSPATH -encoding UTF-8 $(find src/main/java -name '*.java') -d target/classes
    cp src/main/resources/application.* target/classes 2>/dev/null
}

function run() {
    # compile only if 'target/classes' is not present or is empty with "java.autobuild.enabled": true
    if ! ls target/classes/* >/dev/null 2>/dev/null; then
        compile
    else
        build_classpath
    fi
    # fetch MAIN_CLASS from cache file, build if not present
    [ ! -f target/.main-class ] && build_mainclass
    local MAIN_CLASS="$( < target/.main-class)"
    # 
    echo "running: $MAIN_CLASS" &&
    java -Dfile.encoding=UTF-8 -Dsun.stdout.encoding=UTF-8 -cp $CLASSPATH $MAIN_CLASS
}

function wipe() {
    unset -f build_classpath build_mainclass compile run wipe
    unset CLASSPATH
    rm -f target/.classpath target/.main-class
}

# execute run() with '--run' only to source functions without execution
if test "$1" = "--run"; then
    run
fi
