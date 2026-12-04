public with sharing class InventoryService {

    public static Integer getAvailableInventory(String productCode) {

        Map<String, Integer> inventoryMap = new Map<String, Integer>{
            'MW001'    => 25, // Panasonic Microwave Oven
            'MW002'    => 40, // LG NeoChef 25L Smart Inverter Microwave
            'MW003'    => 47, // Samsung 23L Grill Microwave Oven
            'MW004'    => 20, // IFB 24L Convection Microwave Oven
            'MW005'    => 52, // Whirlpool 20L Solo Microwave Oven
            'BA-001'   => 35, // Philips Hair Dryer HD1200
            'BA-002'   => 18, // Dyson Hair Straightener
            'BA-003'   => 42, // Havells Hair Curler
            'BA-004'   => 27, // Beurer Body Massager
            'KA-002'   => 56, // Prestige Electric Kettle
            'SPA-003'  => 33, // Puma Performance Sports Jacket
            'SPS-003'  => 21, // Puma Velocity Running Shoes
            'KA-001'   => 31, // Philips Coffee Machine
            'SPS-001'  => 46, // Nike Air Zoom Running Shoes
            'SPA-001'  => 29, // Nike Dri-FIT Sports T-Shirt
            'SPA-004'  => 37, // Under Armour Compression T-Shirt
            'SPS-002'  => 24, // Adidas Ultraboost Sports Shoes
            'SPS-004'  => 41, // ASICS Gel-Kayano Training Shoes
            'DW667'    => 14, // Dishwasher
            'CLW-0234' => 32, // Claw Clip
            'EK006'    => 23, // Bosch Dishwasher
            'MEC007'   => 38, // Mini electric choppers
            'SCM0071'  => 19, // Smart Cooker
            'PFW005'   => 44, // Plum Facewash
            'BSS009'   => 26  // Basketball sneaker
        };

        return inventoryMap.containsKey(productCode)
            ? inventoryMap.get(productCode)
            : 0;
    }
}