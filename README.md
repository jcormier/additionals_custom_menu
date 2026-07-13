# Additionals Custom Menu

Local Critical Link plugin (rm #26669). Restores the two top-menu features the
[additionals](https://github.com/alphanodes/additionals) plugin removed
upstream in v3.0.6 ("Remove feature custom top menu items"), which we relied
on while running additionals 3.0.4 on Redmine 4.2:

1. **Custom top-menu links** (Shipping Request, IT Ticket, ECR Request,
   ECR List, ECR Request List) — role-gated, rendered left of Help.
2. **Account dropdown** — the logged-in user's name (top right) becomes a
   hover dropdown with My page / My account / Administration (admins only) /
   Sign out. The stock My account and Sign out links move into the dropdown.

## Settings

Administration → Plugins → Additionals Custom Menu → Configure.

The plugin migration (`db/migrate/001_import_orphaned_additionals_settings.rb`)
**moves** the orphaned `custom_menu0..4` values out of
`Setting.plugin_additionals` into this plugin's own setting
(`plugin_additionals_custom_menu`) when the plugin is first installed.
Plugin migrations run at boot, before anyone can open the settings UI —
which matters, because additionals ≥3.0.6 no longer knows those keys and
saving its settings page silently wipes them (observed on the test box after
the cutover rehearsal). The plugin deliberately does **not** read
`plugin_additionals` at runtime for the same reason. If the orphaned keys
are already gone when the migration runs, it is a no-op and the links can be
entered manually in the settings UI. Rolling back
(`rake redmine:plugins:migrate NAME=additionals_custom_menu VERSION=0`)
moves the values back into `plugin_additionals`.

Role gating semantics (ported from additionals 3.0.5):

- **Non member** selected → every logged-in user sees the link
- **Anonymous** selected → users with no role in any active project see it
- otherwise → shown if the user holds one of the selected roles in an
  active project

## Implementation notes

- Menu items are (re)built per request from the
  `view_layouts_base_html_head` hook, the same pattern additionals itself
  uses for its Help submenu, because visibility is per-user while
  `Redmine::MenuManager.map(:top_menu)` is global.
- The dropdown JS/CSS is self-contained (scoped to `#loggedas`); it copies
  the additionals `.menu-children` look but does not depend on additionals
  keeping that (now orphaned) CSS.
- One data-only migration (the settings import above), no tables, no gems.
  Requires Redmine ≥ 6.1. Tested on 6.1.3 (sameersbn/redmine:6.1.3-2 image).
