package com.acme.base;

import java.util.List;

public class LegacyCsvWriter {

    public String write(List<String> values) {
        return String.join(";", values);
    }
}
