package com.acme.broken;

import com.acme.base.TextUtils;

/** A real user of the helper that can never be compiled. Don't repair it. */
public class Broken {

    public boolean check() {
        int x = "not an int";
        return TextUtils.isBlank("");
    }
}
