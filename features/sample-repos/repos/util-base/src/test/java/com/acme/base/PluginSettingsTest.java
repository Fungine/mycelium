package com.acme.base;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.TimeZone;
import org.junit.jupiter.api.Test;

/** Passes only while the plugin settings of the parent arrive. */
class PluginSettingsTest {

    @Test
    void timeZoneComesFromTheParent() {
        assertEquals("Pacific/Auckland", TimeZone.getDefault().getID());
    }
}
