package com.acme.base;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import org.apache.commons.io.IOUtils;

public final class MailUtils {

    private MailUtils() {
    }

    public static boolean isAddress(String text) {
        return !TextUtils.isBlank(text) && text.contains("@");
    }

    public static String readTemplate(InputStream template) throws IOException {
        return IOUtils.toString(template, StandardCharsets.UTF_8);
    }
}
