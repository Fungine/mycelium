package com.acme.trading.dao;

import com.acme.spring.TextUtils;
import com.acme.trading.domain.Trade;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

public class TradeDao {

    public List<Trade> find(Connection connection, String filter) throws SQLException {
        var filtered = !TextUtils.isBlank(filter);
        var sql = "SELECT ID, TEXT FROM TRADE" + (filtered ? " WHERE TEXT = ?" : "");
        try (var statement = connection.prepareStatement(sql)) {
            if (filtered) {
                statement.setString(1, filter);
            }
            try (var rows = statement.executeQuery()) {
                var trades = new ArrayList<Trade>();
                while (rows.next()) {
                    trades.add(Trade.from(rows));
                }
                return trades;
            }
        }
    }
}
