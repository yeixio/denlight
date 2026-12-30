module github.com/yeixio/lusoria/pluginsdk/examples/stories

go 1.24

require github.com/yeixio/lusoria/pluginsdk v0.0.0

// The example builds against the SDK next to it. A plugin of your own
// requires a released SDK instead: go get github.com/yeixio/lusoria/pluginsdk@latest
replace github.com/yeixio/lusoria/pluginsdk => ../..
