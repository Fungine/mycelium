package com.acme.trading.dao;

import org.hibernate.Version;

public class OrmInfo {

    public static String version() {
        return Version.getVersionString();
    }
}
