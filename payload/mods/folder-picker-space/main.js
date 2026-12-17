// Pick a folder before making a space, instead of starting in the focused
// terminal's folder. Opens the system picker at once (`pickFolder`), then
// makes a space on this computer in the picked folder. Opened as a dialog
// by ctrl-shift-n and the palette ("New space in a folder…").
// props { machine }: make the space on that machine instead, with no picker
// (the picker is this computer's).

import { View, div } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { props, closeOverlay, pickFolder, run, theme, checking } from "herdr";

export default class NewSpaceFolder extends View {
  init(_props, cx) {
    this.cx = cx;
    this.handle = cx.focus_handle();
    this.handle.focus();
    this.picking = false;
    // `herdr-app check` runs init for real: never pop the picker there.
    if (!checking()) this.choose();
  }

  async choose() {
    if (this.picking || this.gone) return;
    const p = props() ?? {};
    if (p.machine) {
      this.gone = true;
      closeOverlay(p.overlay);
      run("space.new", { machine: p.machine });
      return;
    }
    this.picking = true;
    this.cx.notify();
    const folder = await pickFolder({ prompt: "Start here" })
      .catch((error) => { this.error = String(error); return null; });
    this.picking = false;
    if (this.gone) return;
    this.gone = true;
    closeOverlay(p.overlay);
    if (folder) run("space.new", { folder, machine: "", argv: ["claude"] });
  }

  render() {
    const t = theme();
    const button = (id, label, primary, action) => h_flex().id(id).h(32).px(14).items_center().rounded(8)
      .border_1().border_color(primary ? t.solid : t.input).bg(primary ? t.solid : t.raised)
      .text_color(primary ? t.solid_foreground : t.foreground).text_size(12.5).font_medium().cursor_pointer()
      .hover(s => s.opacity(0.88)).on_click(action).child(label);
    return v_flex().id("folder-picker-space").track_focus(this.handle).w_full().min_h(0).p(18).gap(10).bg(t.popover).text_color(t.foreground)
      .on_key_down((e, cx) => {
        if (e.key === "enter" && !this.picking) this.choose();
        else if (e.key === "escape") { this.gone = true; closeOverlay(props().overlay); }
        else return;
        cx.stop_propagation();
      })
      .child(h_flex().items_center().child(div().flex_1().text_size(15).font_semibold().child("New space"))
        .child(div().text_size(11).text_color(t.dim).child("Esc")))
      .child(div().text_size(12).text_color(this.error ? t.error : t.muted)
        .child(this.error ?? (this.picking ? "Pick the folder this space starts in…" : "The system folder picker chooses where this space starts.")))
      .child(h_flex().pt(6).gap(8).justify_end()
        .child(button("ns-cancel", "Cancel", false, () => { this.gone = true; closeOverlay(props().overlay); }))
        .child(button("ns-pick", "Choose folder…", true, () => this.choose())));
  }
}
