package main

import (
 "fmt"
 "strings"
 "github.com/pablopunk/nvm/native/internal/ext/api"
)

func Commands(ctx api.Context) ([]api.Command, error) {
 return []api.Command{{ID:"themes", Title:"Switch Omarchy Theme", Subtitle:"Choose an installed Omarchy theme", Keywords:[]string{"omarchy", "theme", "appearance"}}}, nil
}

func RunAction(ctx api.Context, in api.Invocation) (api.Result, error) {
 if ctx.System().OS() != "linux" { return api.Result{}, fmt.Errorf("Omarchy themes require Linux with Omarchy installed") }
 switch in.Ref.ID {
 case "themes":
  v := api.ListView("Omarchy Themes")
  v.Placeholder = "Filter themes"
  v.Source = &api.DataSource{Loader:"themes", Retry:true}
  v.EmptyView = &api.EmptyState{Title:"No themes found", Subtitle:"Install an Omarchy theme and try again"}
  return api.Result{View:&v, Navigation:api.NavPush}, nil
 case "set":
  name := in.Ref.Args["name"]
  if name == "" { return api.Result{}, fmt.Errorf("Theme name is missing") }
  r, err := ctx.Desktop().Shell().Exec("omarchy-theme-set", []string{name}, api.ShellOptions{TimeoutMs:30000, OutputLimit:10000})
  if err != nil { return api.Result{}, fmt.Errorf("Could not run omarchy-theme-set: %v", err) }
  if r.ExitCode != 0 { return api.Result{}, fmt.Errorf("Could not set theme: %s", strings.TrimSpace(r.Stderr)) }
  return api.Result{Toast:&api.Toast{Message:"Theme set to "+name, Tone:"success"}}, nil
 }
 return api.Result{}, fmt.Errorf("Unknown action")
}

func themeColor(name string) api.Color {
 n := strings.ToLower(name)
 switch {
 case strings.Contains(n,"rose"), strings.Contains(n,"sakura"), strings.Contains(n,"pink"): return api.ColorPink
 case strings.Contains(n,"dracula"), strings.Contains(n,"catppuccin"), strings.Contains(n,"purple"), strings.Contains(n,"violet"): return api.ColorPurple
 case strings.Contains(n,"gruvbox"), strings.Contains(n,"orange"), strings.Contains(n,"sunset"), strings.Contains(n,"ember"): return api.ColorOrange
 case strings.Contains(n,"nord"), strings.Contains(n,"tokyo"), strings.Contains(n,"blue"), strings.Contains(n,"ocean"): return api.ColorBlue
 case strings.Contains(n,"everforest"), strings.Contains(n,"green"), strings.Contains(n,"forest"): return api.ColorGreen
 case strings.Contains(n,"solarized"), strings.Contains(n,"yellow"): return api.ColorYellow
 case strings.Contains(n,"red"), strings.Contains(n,"ruby"): return api.ColorRed
 case strings.Contains(n,"teal"), strings.Contains(n,"cyan"): return api.ColorTeal
 }
 return api.ColorNone
}

func LoadItems(ctx api.Context, loader string) ([]api.Item, error) {
 if loader != "themes" { return nil, fmt.Errorf("Unknown loader") }
 if ctx.System().OS() != "linux" { return nil, fmt.Errorf("Omarchy themes require Linux with Omarchy installed") }
 r, err := ctx.Desktop().Shell().Exec("omarchy-theme-list", nil, api.ShellOptions{TimeoutMs:10000, OutputLimit:100000})
 if err != nil { return nil, fmt.Errorf("Could not run omarchy-theme-list: %v", err) }
 if r.ExitCode != 0 { return nil, fmt.Errorf("Could not list themes: %s", strings.TrimSpace(r.Stderr)) }
 var items []api.Item
 for _, line := range strings.Split(r.Stdout, "\n") {
  name := strings.TrimSpace(line)
  if name == "" { continue }
  a := api.Run("set", "Apply Theme", map[string]string{"name":name})
  color := themeColor(name)
  items = append(items, api.Item{ID:name, Title:name, Icon:"palette", Appearance:&api.Appearance{Foreground:color}, Primary:api.Primary(a)})
 }
 return items, nil
}
