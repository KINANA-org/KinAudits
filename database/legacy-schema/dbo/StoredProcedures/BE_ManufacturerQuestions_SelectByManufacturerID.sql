






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_ManufacturerQuestions_SelectByManufacturerID]

@manufacturerId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        manufacturersQuestions.*
FROM            manufacturersQuestions where manufacturerId = @manufacturerId

END

GO

