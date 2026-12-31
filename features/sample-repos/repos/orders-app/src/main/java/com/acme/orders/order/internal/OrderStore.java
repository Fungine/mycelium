package com.acme.orders.order.internal;

import java.sql.Connection;
import java.sql.SQLException;
import org.springframework.stereotype.Repository;

@Repository
public class OrderStore {

    public int save(Connection db, String customer) throws SQLException {
        try (var create = db.createStatement()) {
            create.execute("create table if not exists orders (customer varchar(100))");
        }
        try (var insert = db.prepareStatement("insert into orders (customer) values (?)")) {
            insert.setString(1, customer);
            return insert.executeUpdate();
        }
    }
}
