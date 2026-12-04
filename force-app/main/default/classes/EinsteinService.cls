public with sharing class EinsteinService {

    private static final String PROMPT_TEMPLATE =
        'Alternative_Product_Recommendation';

    public static String getRecommendations(
        Map<String, Object> businessContext
    ) {

        String businessContextJson =
            JSON.serializePretty(businessContext);

        Map<String, ConnectApi.WrappedValue> inputParams =
            new Map<String, ConnectApi.WrappedValue>();

        ConnectApi.WrappedValue contextValue =
            new ConnectApi.WrappedValue();

        contextValue.value = businessContextJson;

        inputParams.put(
            'Input:Business_Context',
            contextValue
        );

        ConnectApi.EinsteinPromptTemplateGenerationsInput input =
            new ConnectApi.EinsteinPromptTemplateGenerationsInput();

        input.inputParams = inputParams;
        input.isPreview = false;

        input.additionalConfig =
            new ConnectApi.EinsteinLlmAdditionalConfigInput();

        input.additionalConfig.applicationName =
            'PromptBuilderPreview';

        try {

            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation response =
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                    PROMPT_TEMPLATE,
                    input
                );

            if (response.generations != null &&
                !response.generations.isEmpty()) {

                return response.generations[0].text;
            }

            return null;

        } catch (Exception ex) {

    throw new AuraHandledException(
        ex.getTypeName()
        + ' | ' +
        ex.getMessage()
    );

}
    }
}