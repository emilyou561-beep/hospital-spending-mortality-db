import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import xgboost as xgb
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.linear_model import LinearRegression
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import r2_score, mean_squared_error

df = pd.read_csv('../data/analytic_dataset.csv')

cols = ['spend_pre_k', 'spend_during_k', 'spend_post_k', 'cmi', 'dsh_pct',
        'log_volume', 'log_beds', 'major_teaching', 'emergency']
X = pd.get_dummies(df[cols + ['teaching', 'urban', 'ownership', 'State']], drop_first=True, dtype=float)
y = df['mortality']

X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=544)

models = {
    'linear': LinearRegression(),
    'random forest': RandomForestRegressor(n_estimators=500, min_samples_leaf=5, max_features=0.3, random_state=544),
    'xgboost': xgb.XGBRegressor(n_estimators=600, max_depth=2, learning_rate=0.05, subsample=0.8, random_state=544)
}

results = []
for name, model in models.items():
    cv = cross_val_score(model, X_train, y_train, cv=5, scoring='r2').mean()
    model.fit(X_train, y_train)
    pred = model.predict(X_test)
    r2 = r2_score(y_test, pred)
    rmse = np.sqrt(mean_squared_error(y_test, pred))
    results.append([name, round(cv, 3), round(r2, 3), round(rmse, 3)])

results = pd.DataFrame(results, columns=['model', 'cv_r2', 'test_r2', 'test_rmse'])
print(results)
results.to_csv('model_comparison.csv', index=False)

# shap values from xgboost (last column is the baseline)
booster = models['xgboost'].get_booster()
shap = booster.predict(xgb.DMatrix(X_test), pred_contribs=True)[:, :-1]
shap = pd.DataFrame(shap, columns=X.columns, index=X_test.index)

importance = shap.abs().mean().sort_values(ascending=False)
print(importance.head(10))

importance.head(10).sort_values().plot(kind='barh')
plt.xlabel('mean |SHAP| (mortality, % points)')
plt.tight_layout()
plt.savefig('figures/shap_summary.png', dpi=150)
plt.close()

for col in ['spend_post_k', 'spend_during_k']:
    plt.scatter(X_test[col], shap[col], c=X_test['cmi'], cmap='coolwarm', s=10)
    plt.colorbar(label='case mix index')
    plt.xlabel(col)
    plt.ylabel('SHAP value')
    plt.tight_layout()
    plt.savefig('figures/shap_' + col.replace('_k', '') + '.png', dpi=150)
    plt.close()
