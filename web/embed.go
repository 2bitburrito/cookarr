// Package web embeds the built frontend (web/dist) into the Go binary.
package web

import "embed"

//go:embed dist
var DistFS embed.FS
