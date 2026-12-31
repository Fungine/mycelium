package com.acme.trading.service;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.Properties;

public class BatchSettings {

    public static int size() {
        try (var in = BatchSettings.class.getResourceAsStream("/notify.properties")) {
            var properties = new Properties();
            properties.load(in);
            return Integer.parseInt(properties.getProperty("batch.size"));
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }
}
