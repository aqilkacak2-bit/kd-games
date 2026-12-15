/// obj_guide - Create: BYTE, the little guide bot (spr_guide_bot). Floats next to you during the tutorial
/// (scr_kd_tutorial), cheers when you finish a task, flies off when it's over.
t       = irandom(100);
age     = 0;            // steps since it arrived (for its expressions: wide-eyed at first, blinking)
facing  = 1;
happy   = 0;            // 1 -> 0: a squash-and-stretch hop + sparkles when you complete a task
leaving = false;        // true = flying away (then it's gone)
alpha   = 0;            // fades in when it arrives
panel_a = 0;            // the task panel fades in / out
