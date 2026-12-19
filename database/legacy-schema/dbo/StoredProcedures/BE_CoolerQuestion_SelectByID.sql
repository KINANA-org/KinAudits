






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_CoolerQuestion_SelectByID]

@manufacturerId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        coolersQuestions.*
FROM            coolersQuestions where manufacturerId = @manufacturerId

END

GO

