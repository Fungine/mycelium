package com.acme.trading.domain;

import java.sql.ResultSet;
import java.sql.SQLException;

public record Trade(String id, String text) {

    public static Trade from(ResultSet row) throws SQLException {
        return new Trade(row.getString("ID"), row.getString("TEXT"));
    }
}
