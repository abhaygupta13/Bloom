public class LeasingChargeMappingsUtil {

    private static LeasingChargeMappingsConfig config;

    private static LeasingChargeMappingsConfig getConfig() {
        if (config == null) {
            List<StaticResource> srs = [
                SELECT Body
                FROM StaticResource
                WHERE Name = 'leasingOCCatSubCatCTData'
                LIMIT 1
            ];

            if (!srs.isEmpty()) {
                config = (LeasingChargeMappingsConfig)
                    JSON.deserialize(
                        srs[0].Body.toString(),
                        LeasingChargeMappingsConfig.class
                    );
            } else {
                config = new LeasingChargeMappingsConfig();
                config.typeToConditionTypeMap = new Map<String, String>();
                config.thirdPartyTypeToConditionTypeMap = new Map<String, String>();
                config.typeToSubCategoryMap = new Map<String, String>();
            }
        }

        return config;
    }

    public static Map<String, String> getTypeToConditionTypeMap() {
        return getConfig().typeToConditionTypeMap;
    }

    public static Map<String, String> getThirdPartyTypeToConditionTypeMap() {
        return getConfig().thirdPartyTypeToConditionTypeMap;
    }

    public static Map<String, String> getTypeToSubCategoryMap() {
        return getConfig().typeToSubCategoryMap;
    }

    public class LeasingChargeMappingsConfig {
        public Map<String, String> typeToConditionTypeMap;
        public Map<String, String> thirdPartyTypeToConditionTypeMap;
        public Map<String, String> typeToSubCategoryMap;
    }
    
    public static Map<String, String> getBeingTowardsToShortCodeMap() {
        List<StaticResource> srs = [
            SELECT Body
            FROM StaticResource
            WHERE Name = 'leasingBeingTowardsShortCodes'
            LIMIT 1
        ];

        if (!srs.isEmpty()) {
            return (Map<String, String>) JSON.deserialize(
                srs[0].Body.toString(),
                Map<String, String>.class
            );
        }

        return new Map<String, String>();
    }
}