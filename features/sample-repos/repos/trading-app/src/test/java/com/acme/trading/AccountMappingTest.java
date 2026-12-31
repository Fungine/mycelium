package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.hibernate.boot.MetadataSources;
import org.hibernate.boot.registry.StandardServiceRegistryBuilder;
import org.junit.jupiter.api.Test;

class AccountMappingTest {

    @Test
    void theMappingFileIsRead() {
        var registry = new StandardServiceRegistryBuilder()
                .applySetting("hibernate.dialect", "org.hibernate.dialect.H2Dialect")
                .applySetting("hibernate.boot.allow_jdbc_metadata_access", false)
                .build();
        assertEquals(1, new MetadataSources(registry).addResource("trading.hbm.xml").buildMetadata().getEntityBindings().size());
    }
}
