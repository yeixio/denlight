module github.com/yeixio/denlight/pluginsdk/examples/stories

go 1.24

require github.com/yeixio/denlight/pluginsdk v0.0.0

// The example builds against the SDK next to it. A plugin of your own
// requires a released SDK instead: go get github.com/yeixio/denlight/pluginsdk@latest
replace github.com/yeixio/denlight/pluginsdk => ../..
